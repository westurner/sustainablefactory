//! Quantum Biological Simulation (`bio`) submodule (`BIO-QCI-01`..`16`).

pub mod amyloid_orbifold_gebr;
pub mod c64;
pub mod gr_qscgrn;
pub mod madness_pno_io;
pub mod moire_polariton_biosensor;
pub mod mpemba_optimizer;
pub mod qci_osid_grn;
pub mod repressilator_plabic_vrc;
pub mod superradiant_bio;
pub mod unification_benchmarks;

pub use amyloid_orbifold_gebr::{AmyloidOrbifoldGEBR, StericZipperPolymorph};
pub use gr_qscgrn::{
    EpigeneticPerturbationAudit, RustGrQscGRN, ddg_to_occupancy_ratio, entire_exp_dyson_silencing,
    load_quantumgrn_tsv, plabic_1loop_fanout_cut, signed_dyson_silencing,
    vrc_signed_pole_free_cut,
};
pub use madness_pno_io::MadnessPnoTensors;
pub use moire_polariton_biosensor::MoirePolaritonGr26;
pub use mpemba_optimizer::{
    MpembaFoldingAudit, optimize_mpemba_siphon, run_mpemba_hairpin_benchmark,
    step_gksl_mpemba_rk2, trace_distance_hermitian,
};
pub use qci_osid_grn::QciOsidGrnEngine;
pub use repressilator_plabic_vrc::Gr24RepressilatorSim;
pub use superradiant_bio::{
    BioQci17Lh2SuperabsorptionAudit, BioQci18TryptophanSuperradianceAudit,
    MoirePolaritonEnzMaxwellBlochAudit, TsbZeldovichOamFilterAudit,
    run_bio_qci_06_enz_maxwell_bloch_audit, run_bio_qci_17_lh2_superabsorption,
    run_bio_qci_18_tryptophan_fibril_superradiance, run_tsb_zeldovich_oam_mode_filter,
};
pub use unification_benchmarks::{
    run_bio_qci_09_ggkba_chromatin, run_bio_qci_10_slavnov_dpp_perturb_seq,
    run_bio_qci_11_berry_bifurcation, run_bio_qci_12_landauer_bures_bound,
    run_bio_qci_13_twistor_knot_writhe, run_bio_qci_15_ddf_ntgs_idp_llps,
    run_bio_qci_16_cryptic_pocket_chaperonin,
};

#[cfg(feature = "python")]
use pyo3::prelude::*;

#[cfg(feature = "python")]
pub fn register_bio_submodule(parent: &Bound<'_, PyModule>) -> PyResult<()> {
    let bio_mod = PyModule::new(parent.py(), "bio")?;
    bio_mod.add_class::<Gr24RepressilatorSim>()?;
    bio_mod.add_class::<QciOsidGrnEngine>()?;
    bio_mod.add_class::<MpembaFoldingAudit>()?;
    bio_mod.add_function(wrap_pyfunction!(
        mpemba_optimizer::py_run_mpemba_hairpin_benchmark,
        &bio_mod
    )?)?;
    bio_mod.add_class::<MoirePolaritonGr26>()?;
    bio_mod.add_class::<StericZipperPolymorph>()?;
    bio_mod.add_class::<AmyloidOrbifoldGEBR>()?;
    bio_mod.add_class::<RustGrQscGRN>()?;
    bio_mod.add_class::<EpigeneticPerturbationAudit>()?;
    bio_mod.add_function(wrap_pyfunction!(
        gr_qscgrn::py_signed_dyson_silencing,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        gr_qscgrn::py_plabic_1loop_fanout_cut,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        gr_qscgrn::py_vrc_signed_pole_free_cut,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        gr_qscgrn::py_entire_exp_dyson_silencing,
        &bio_mod
    )?)?;
    bio_mod.add_class::<MadnessPnoTensors>()?;
    bio_mod.add_class::<MoirePolaritonEnzMaxwellBlochAudit>()?;
    bio_mod.add_class::<BioQci17Lh2SuperabsorptionAudit>()?;
    bio_mod.add_class::<BioQci18TryptophanSuperradianceAudit>()?;
    bio_mod.add_class::<TsbZeldovichOamFilterAudit>()?;
    bio_mod.add_function(wrap_pyfunction!(
        superradiant_bio::py_run_bio_qci_06_enz_maxwell_bloch_audit,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        superradiant_bio::py_run_bio_qci_17_lh2_superabsorption,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        superradiant_bio::py_run_bio_qci_18_tryptophan_fibril_superradiance,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        superradiant_bio::py_run_tsb_zeldovich_oam_mode_filter,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_09_ggkba_chromatin,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_10_slavnov_dpp_perturb_seq,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_11_berry_bifurcation,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_12_landauer_bures_bound,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_13_twistor_knot_writhe,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_15_ddf_ntgs_idp_llps,
        &bio_mod
    )?)?;
    bio_mod.add_function(wrap_pyfunction!(
        unification_benchmarks::py_run_bio_qci_16_cryptic_pocket_chaperonin,
        &bio_mod
    )?)?;
    parent.add_submodule(&bio_mod)?;
    Ok(())
}
