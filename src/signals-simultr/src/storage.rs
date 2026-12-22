//! Multi-format columnar & scientific storage reusing `signals-numerical-adapter`
//! (`hdf5-pure`, `vortex`) and Apache `arrow-array` / `arrow-schema`.

use serde::{Deserialize, Serialize};

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct StorageCapabilities {
    pub sqlite_enabled: bool,
    pub hdf5_enabled: bool,
    pub vortex_enabled: bool,
    pub arrow_enabled: bool,
}

pub fn storage_capabilities() -> StorageCapabilities {
    StorageCapabilities {
        sqlite_enabled: cfg!(feature = "sqlite"),
        hdf5_enabled: cfg!(feature = "hdf5"),
        vortex_enabled: cfg!(feature = "vortex"),
        arrow_enabled: cfg!(feature = "arrow"),
    }
}

/// Build an Apache Arrow `RecordBatch` of `(x, y, z, value)` simulator samples.
#[cfg(feature = "arrow")]
pub fn samples_to_arrow_batch(
    xs: Vec<f32>,
    ys: Vec<f32>,
    zs: Vec<f32>,
    values: Vec<f32>,
) -> Result<arrow_array::RecordBatch, String> {
    use std::sync::Arc;

    use arrow_array::{Float32Array, RecordBatch};
    use arrow_schema::{DataType, Field, Schema};

    let n = values.len();
    if xs.len() != n || ys.len() != n || zs.len() != n {
        return Err("Arrow batch column lengths must match".to_string());
    }
    let schema = Arc::new(Schema::new(vec![
        Field::new("x", DataType::Float32, false),
        Field::new("y", DataType::Float32, false),
        Field::new("z", DataType::Float32, false),
        Field::new("value", DataType::Float32, false),
    ]));
    RecordBatch::try_new(
        schema,
        vec![
            Arc::new(Float32Array::from(xs)),
            Arc::new(Float32Array::from(ys)),
            Arc::new(Float32Array::from(zs)),
            Arc::new(Float32Array::from(values)),
        ],
    )
    .map_err(|e| e.to_string())
}

/// Async-safe writer for a contiguous `f32` simulator field to a compressed Vortex (`.vortex`) file,
/// mirroring `signals-numerical-adapter/src/bin/jhtdb_vortex_export.rs`.
#[cfg(feature = "vortex")]
pub async fn write_f32_vortex_async(path: &std::path::Path, values: Vec<f32>) -> Result<(), String> {
    use vortex::VortexSessionDefault;
    use vortex::array::IntoArray;
    use vortex::array::arrays::PrimitiveArray;
    use vortex::array::validity::Validity;
    use vortex::file::WriteOptionsSessionExt;
    use vortex::io::session::RuntimeSessionExt;
    use vortex::session::VortexSession;

    let array = PrimitiveArray::new(
        values.into_iter().collect::<vortex::buffer::Buffer<f32>>(),
        Validity::NonNullable,
    );
    let session = VortexSession::default().with_tokio();
    let mut file = tokio::fs::File::create(path).await.map_err(|e| e.to_string())?;
    session
        .write_options()
        .write(&mut file, array.into_array().to_array_stream())
        .await
        .map_err(|e| e.to_string())?;
    Ok(())
}

/// Blocking convenience wrapper around [`write_f32_vortex_async`] (call outside a Tokio runtime).
#[cfg(feature = "vortex")]
pub fn write_f32_vortex(path: &std::path::Path, values: Vec<f32>) -> Result<(), String> {
    let runtime = tokio::runtime::Runtime::new().map_err(|e| e.to_string())?;
    runtime.block_on(write_f32_vortex_async(path, values))
}

/// Inspect an HDF5 file via `hdf5-pure` (reusing `signals-numerical-adapter`'s HDF5 dependency)
/// and return its root group entry names.
#[cfg(feature = "hdf5")]
pub fn inspect_hdf5_file(path: &std::path::Path) -> Result<Vec<String>, String> {
    let reader = hdf5_pure::File::open(path).map_err(|e| format!("hdf5 open failed: {e:?}"))?;
    let root = reader.root();
    let mut members = root
        .groups()
        .map_err(|e| format!("hdf5 groups failed: {e:?}"))?;
    let mut datasets = root
        .datasets()
        .map_err(|e| format!("hdf5 datasets failed: {e:?}"))?;
    members.append(&mut datasets);
    Ok(members)
}
