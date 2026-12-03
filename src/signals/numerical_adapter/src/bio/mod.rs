//! Quantum Biological Simulation (`bio`) submodule (`BIO-QCI-01`, `02`, `04`, `06`, `14`).

pub mod amyloid_orbifold_gebr;
pub mod c64;
pub mod moire_polariton_biosensor;
pub mod mpemba_optimizer;
pub mod qci_osid_grn;
pub mod repressilator_plabic_vrc;

pub use amyloid_orbifold_gebr::{AmyloidOrbifoldGEBR, StericZipperPolymorph};
pub use moire_polariton_biosensor::MoirePolaritonGr26;
pub use mpemba_optimizer::{
    MpembaFoldingAudit, optimize_mpemba_siphon, run_mpemba_hairpin_benchmark,
    step_gksl_mpemba_rk2, trace_distance_hermitian,
};
pub use qci_osid_grn::QciOsidGrnEngine;
pub use repressilator_plabic_vrc::Gr24RepressilatorSim;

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
    parent.add_submodule(&bio_mod)?;
    Ok(())
}
