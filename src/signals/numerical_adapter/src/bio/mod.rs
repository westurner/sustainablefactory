//! Quantum Biological Simulation (`bio`) submodule (`BIO-QCI-01`, `02`, `04`, `06`, `14`).

pub mod amyloid_orbifold_gebr;
pub mod c64;
pub mod moire_polariton_biosensor;
pub mod mpemba_optimizer;
pub mod qci_osid_grn;
pub mod repressilator_plabic_vrc;
pub mod unification_benchmarks;

pub use amyloid_orbifold_gebr::{AmyloidOrbifoldGEBR, StericZipperPolymorph};
pub use moire_polariton_biosensor::MoirePolaritonGr26;
pub use mpemba_optimizer::{
    MpembaFoldingAudit, optimize_mpemba_siphon, run_mpemba_hairpin_benchmark,
    step_gksl_mpemba_rk2, trace_distance_hermitian,
};
pub use qci_osid_grn::QciOsidGrnEngine;
pub use repressilator_plabic_vrc::Gr24RepressilatorSim;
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
