//! `SRB-2`: Reusing `crate::superradiance` (`CP^1`/ENZ Maxwell–Bloch solitons,
//! Yang 2021 time-reversed superabsorption, Dicke radiative QY, and Zel'dovich
//! OAM rotational amplification) directly inside `BIO-QCI-06`, `BIO-QCI-17`,
//! `BIO-QCI-18`, and `TSB`.

use crate::bio::MoirePolaritonGr26;
use crate::superradiance::{
    maxwell_bloch_enz_rabi_coupling, simulate_grassmannian_maxwell_bloch_sit_and_enz,
    simulate_superabsorption_dicke_nonlinear_reversal, superabsorption_complete_time,
    superabsorption_eod, superradiant_frequency_drag, superradiant_radiative_quantum_efficiency,
    zeldovich_reflection_sq,
};

#[cfg(feature = "python")]
use pyo3::prelude::*;

/// `BIO-QCI-06` Dynamical $\mathbb{CP}^1$/ENZ Maxwell–Bloch + Weak-Field Superabsorption Audit.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct MoirePolaritonEnzMaxwellBlochAudit {
    pub f_beta: f64,
    pub static_rabi_cm1: f64,
    pub static_cooperativity: f64,
    pub enz_rabi_boost_factor: f64,
    pub enz_cooperativity: f64,
    pub rescued_into_strong_coupling: bool,
    pub cp1_bloch_norm_max_err: f64,
    pub sit_2pi_pulse_area: f64,
    pub slab_energy_rel_err: f64,
    pub superabsorption_eod_ratio: f64,
    pub dragged_freq_cm1: f64,
}

#[cfg(feature = "python")]
#[pymethods]
impl MoirePolaritonEnzMaxwellBlochAudit {
    #[getter]
    fn f_beta(&self) -> f64 {
        self.f_beta
    }
    #[getter]
    fn static_rabi_cm1(&self) -> f64 {
        self.static_rabi_cm1
    }
    #[getter]
    fn static_cooperativity(&self) -> f64 {
        self.static_cooperativity
    }
    #[getter]
    fn enz_rabi_boost_factor(&self) -> f64 {
        self.enz_rabi_boost_factor
    }
    #[getter]
    fn enz_cooperativity(&self) -> f64 {
        self.enz_cooperativity
    }
    #[getter]
    fn rescued_into_strong_coupling(&self) -> bool {
        self.rescued_into_strong_coupling
    }
    #[getter]
    fn cp1_bloch_norm_max_err(&self) -> f64 {
        self.cp1_bloch_norm_max_err
    }
    #[getter]
    fn sit_2pi_pulse_area(&self) -> f64 {
        self.sit_2pi_pulse_area
    }
    #[getter]
    fn slab_energy_rel_err(&self) -> f64 {
        self.slab_energy_rel_err
    }
    #[getter]
    fn superabsorption_eod_ratio(&self) -> f64 {
        self.superabsorption_eod_ratio
    }
    #[getter]
    fn dragged_freq_cm1(&self) -> f64 {
        self.dragged_freq_cm1
    }
}

/// Evaluates the coupled `MoirePolaritonGr26` + $\mathbb{CP}^1$/ENZ Maxwell–Bloch +
/// weak-field superabsorption biosensor audit for a given amyloid $\beta$-sheet fraction `f_beta`.
pub fn run_bio_qci_06_enz_maxwell_bloch_audit(
    f_beta: f64,
    eps_i: f64,
) -> MoirePolaritonEnzMaxwellBlochAudit {
    let sensor = MoirePolaritonGr26::new(22.0, 12.0, 10.0, 4.0);
    let static_rabi = sensor.rabi_splitting_cm1(f_beta);
    let static_c = sensor.cooperativity(f_beta);

    // ENZ normal-field Rabi coupling boost (10x at eps_i = 0.1 -> 100x intensity/cooperativity)
    let enz_rabi_boost = maxwell_bloch_enz_rabi_coupling(1.0, 1.0, 0.0, eps_i);
    let enz_c = static_c * enz_rabi_boost * enz_rabi_boost;
    let rescued = static_c < 1.0 && enz_c > 1.0;

    // Reuses the verified CP^1 Maxwell-Bloch 2*pi SIT & 1D superradiant slab integrator
    let mb = simulate_grassmannian_maxwell_bloch_sit_and_enz(1.0, 1.0, 0.0, eps_i);

    // Weak-field superabsorption EOD ratio (Yang et al. 2021: r_SA = 0.85 vs r_OA = 0.37 -> 357/37)
    let eod_ratio = superabsorption_eod(0.85) / superabsorption_eod(0.37);

    // Frequency dragging between cavity (1625 cm^-1) and amide-I beta-sheet (1630 cm^-1)
    let dragged_freq = superradiant_frequency_drag(1625.0, 1630.0, 12.0, 10.0);

    MoirePolaritonEnzMaxwellBlochAudit {
        f_beta,
        static_rabi_cm1: static_rabi,
        static_cooperativity: static_c,
        enz_rabi_boost_factor: enz_rabi_boost,
        enz_cooperativity: enz_c,
        rescued_into_strong_coupling: rescued,
        cp1_bloch_norm_max_err: mb.bloch_norm_max_err,
        sit_2pi_pulse_area: mb.sit_pulse_area_rad,
        slab_energy_rel_err: mb.spatial_mb_energy_balance_rel_err,
        superabsorption_eod_ratio: eod_ratio,
        dragged_freq_cm1: dragged_freq,
    }
}

/// `BIO-QCI-17`: Photosynthetic `LH2` B850 / `FMO` / Chlorosome Superabsorptive Light Harvesting.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct BioQci17Lh2SuperabsorptionAudit {
    pub n_chromophores: usize,
    pub t0_monomer: f64,
    pub t0_ring: f64,
    pub speedup_factor: f64,
    pub min_photons_after_pi_flip: f64,
    pub capture_fraction: f64,
    pub eod_ring_vs_monomer: f64,
}

#[cfg(feature = "python")]
#[pymethods]
impl BioQci17Lh2SuperabsorptionAudit {
    #[getter]
    fn n_chromophores(&self) -> usize {
        self.n_chromophores
    }
    #[getter]
    fn t0_monomer(&self) -> f64 {
        self.t0_monomer
    }
    #[getter]
    fn t0_ring(&self) -> f64 {
        self.t0_ring
    }
    #[getter]
    fn speedup_factor(&self) -> f64 {
        self.speedup_factor
    }
    #[getter]
    fn min_photons_after_pi_flip(&self) -> f64 {
        self.min_photons_after_pi_flip
    }
    #[getter]
    fn capture_fraction(&self) -> f64 {
        self.capture_fraction
    }
    #[getter]
    fn eod_ring_vs_monomer(&self) -> f64 {
        self.eod_ring_vs_monomer
    }
}

/// Runs `BIO-QCI-17` on an `n_chromophores` photosynthetic ring (default `N = 18` for LH2 B850).
pub fn run_bio_qci_17_lh2_superabsorption(
    n_chromophores: usize,
    n0_photons: f64,
    g_coupling: f64,
) -> BioQci17Lh2SuperabsorptionAudit {
    let n_f = (n_chromophores.max(1)) as f64;
    let rho_eg = 0.5_f64;
    let t0_mono = superabsorption_complete_time(n0_photons, rho_eg, 1.0, g_coupling);
    let t0_ring = superabsorption_complete_time(n0_photons, rho_eg, n_f, g_coupling);

    // Nonlinear Dicke Bloch-sphere reversal verifying collective photon capture
    let nl = simulate_superabsorption_dicke_nonlinear_reversal(
        n0_photons,
        n_f,
        g_coupling,
        0.0,
        3.0 * t0_ring,
        2000,
    );
    let capture_fraction = (1.0 - nl.min_photons / n0_photons.max(1e-12)).clamp(0.0, 1.0);
    let eod_ratio = superabsorption_eod(0.85) / superabsorption_eod(0.37);

    BioQci17Lh2SuperabsorptionAudit {
        n_chromophores,
        t0_monomer: t0_mono,
        t0_ring,
        speedup_factor: t0_mono / t0_ring.max(1e-15),
        min_photons_after_pi_flip: nl.min_photons,
        capture_fraction,
        eod_ring_vs_monomer: eod_ratio,
    }
}

/// `BIO-QCI-18`: Tryptophan Mega-Network UV Superradiance in Microtubules & Amyloid Fibrils.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct BioQci18TryptophanSuperradianceAudit {
    pub n_coh: f64,
    pub monomer_qy: f64,
    pub network_qy: f64,
    pub qy_enhancement_ratio: f64,
    pub dragged_uv_wavelength_nm: f64,
}

#[cfg(feature = "python")]
#[pymethods]
impl BioQci18TryptophanSuperradianceAudit {
    #[getter]
    fn n_coh(&self) -> f64 {
        self.n_coh
    }
    #[getter]
    fn monomer_qy(&self) -> f64 {
        self.monomer_qy
    }
    #[getter]
    fn network_qy(&self) -> f64 {
        self.network_qy
    }
    #[getter]
    fn qy_enhancement_ratio(&self) -> f64 {
        self.qy_enhancement_ratio
    }
    #[getter]
    fn dragged_uv_wavelength_nm(&self) -> f64 {
        self.dragged_uv_wavelength_nm
    }
}

/// Runs `BIO-QCI-18` (Babcock et al. 2024 microtubule/amyloid tryptophan UV superradiance).
pub fn run_bio_qci_18_tryptophan_fibril_superradiance(
    n_coh: f64,
    gamma_r: f64,
    gamma_nr: f64,
) -> BioQci18TryptophanSuperradianceAudit {
    let qy1 = superradiant_radiative_quantum_efficiency(1.0, gamma_r, gamma_nr);
    let qyn = superradiant_radiative_quantum_efficiency(n_coh, gamma_r, gamma_nr);
    // Cooperative redshift / frequency dragging of 280 nm tryptophan absorption toward 335 nm emission
    let dragged_nm = superradiant_frequency_drag(335.0, 280.0, gamma_nr, n_coh * gamma_r);
    BioQci18TryptophanSuperradianceAudit {
        n_coh,
        monomer_qy: qy1,
        network_qy: qyn,
        qy_enhancement_ratio: qyn / qy1.max(1e-15),
        dragged_uv_wavelength_nm: dragged_nm,
    }
}

/// `TSB` OAM Mode-Selective Zel'dovich Amplifier Audit (`ℓ₁ = 1` vs `ℓ₂ = 4`).
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct TsbZeldovichOamFilterAudit {
    pub omega: f64,
    pub omega_rot: f64,
    pub refl_sq_ell1: f64,
    pub refl_sq_ell4: f64,
    pub selectivity_ratio: f64,
    pub selective_amplification_achieved: bool,
}

#[cfg(feature = "python")]
#[pymethods]
impl TsbZeldovichOamFilterAudit {
    #[getter]
    fn omega(&self) -> f64 {
        self.omega
    }
    #[getter]
    fn omega_rot(&self) -> f64 {
        self.omega_rot
    }
    #[getter]
    fn refl_sq_ell1(&self) -> f64 {
        self.refl_sq_ell1
    }
    #[getter]
    fn refl_sq_ell4(&self) -> f64 {
        self.refl_sq_ell4
    }
    #[getter]
    fn selectivity_ratio(&self) -> f64 {
        self.selectivity_ratio
    }
    #[getter]
    fn selective_amplification_achieved(&self) -> bool {
        self.selective_amplification_achieved
    }
}

/// Evaluates selective Zel'dovich OAM amplification on the `TSB` `(ℓ₁ = 1, ℓ₂ = 4)` channels.
pub fn run_tsb_zeldovich_oam_mode_filter(
    omega: f64,
    omega_rot: f64,
    t2: f64,
) -> TsbZeldovichOamFilterAudit {
    let r1 = zeldovich_reflection_sq(omega, 1.0, omega_rot, t2);
    let r4 = zeldovich_reflection_sq(omega, 4.0, omega_rot, t2);
    TsbZeldovichOamFilterAudit {
        omega,
        omega_rot,
        refl_sq_ell1: r1,
        refl_sq_ell4: r4,
        selectivity_ratio: r4 / r1.max(1e-12),
        selective_amplification_achieved: r1 < 1.0 && r4 > 1.0,
    }
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (f_beta=0.02, eps_i=0.1))]
pub fn py_run_bio_qci_06_enz_maxwell_bloch_audit(
    f_beta: f64,
    eps_i: f64,
) -> MoirePolaritonEnzMaxwellBlochAudit {
    run_bio_qci_06_enz_maxwell_bloch_audit(f_beta, eps_i)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n_chromophores=18, n0_photons=4.0, g_coupling=0.05))]
pub fn py_run_bio_qci_17_lh2_superabsorption(
    n_chromophores: usize,
    n0_photons: f64,
    g_coupling: f64,
) -> BioQci17Lh2SuperabsorptionAudit {
    run_bio_qci_17_lh2_superabsorption(n_chromophores, n0_photons, g_coupling)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n_coh=16.0, gamma_r=0.15, gamma_nr=1.0))]
pub fn py_run_bio_qci_18_tryptophan_fibril_superradiance(
    n_coh: f64,
    gamma_r: f64,
    gamma_nr: f64,
) -> BioQci18TryptophanSuperradianceAudit {
    run_bio_qci_18_tryptophan_fibril_superradiance(n_coh, gamma_r, gamma_nr)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (omega=1.0, omega_rot=0.5, t2=0.4))]
pub fn py_run_tsb_zeldovich_oam_mode_filter(
    omega: f64,
    omega_rot: f64,
    t2: f64,
) -> TsbZeldovichOamFilterAudit {
    run_tsb_zeldovich_oam_mode_filter(omega, omega_rot, t2)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_bio_qci_06_enz_rescues_low_f_beta_oligomers() {
        let audit = run_bio_qci_06_enz_maxwell_bloch_audit(0.02, 0.1);
        assert!(audit.static_cooperativity < 1.0);
        assert!(audit.enz_cooperativity > 30.0);
        assert!(audit.rescued_into_strong_coupling);
        assert!(audit.cp1_bloch_norm_max_err < 1e-9);
        assert!((audit.sit_2pi_pulse_area - 2.0 * std::f64::consts::PI).abs() < 1e-2);
        assert!(audit.slab_energy_rel_err < 1e-2);
        assert!((audit.superabsorption_eod_ratio - 357.0 / 37.0).abs() < 1e-12);
    }

    #[test]
    fn test_bio_qci_17_lh2_b850_superabsorption_speedup() {
        let audit = run_bio_qci_17_lh2_superabsorption(18, 4.0, 0.05);
        assert!((audit.speedup_factor - 18.0).abs() < 1e-12);
        assert!(audit.capture_fraction > 0.90);
    }

    #[test]
    fn test_bio_qci_18_tryptophan_network_qy_boost() {
        let audit = run_bio_qci_18_tryptophan_fibril_superradiance(16.0, 0.15, 1.0);
        assert!(audit.network_qy > audit.monomer_qy);
        assert!(audit.network_qy < 1.0);
        assert!(audit.qy_enhancement_ratio > 5.0);
    }

    #[test]
    fn test_tsb_zeldovich_oam_selective_filter() {
        let audit = run_tsb_zeldovich_oam_mode_filter(1.0, 0.5, 0.4);
        assert!(audit.selective_amplification_achieved);
        assert!((audit.refl_sq_ell1 - 0.8).abs() < 1e-12);
        assert!((audit.refl_sq_ell4 - 1.4).abs() < 1e-12);
    }
}
