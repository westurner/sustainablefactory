//! `BIO-QCI-03` Live `MADNESS MRA-PNO` HDF5 (`hdf5-pure`) and Columnar Vortex/Arrow
//! (`vortex`) tensor I/O for `QCI-GXC` + `Tequila` active-space benchmarks.

use std::path::Path;

#[cfg(feature = "python")]
use pyo3::prelude::*;

/// Structured multiwavelet PNO 1- and 2-electron integral archive for `BIO-QCI-03`.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug, PartialEq)]
pub struct MadnessPnoTensors {
    pub e_nuc_core: f64,
    pub n_orb: usize,
    pub n_electrons: usize,
    pub methylated: bool,
    pub basis_origin: String,
    pub artifact_sha256: String,
    pub h1_pno: Vec<f64>,
    pub g2_pno_plabic: Vec<f64>,
}

impl MadnessPnoTensors {
    /// Constructs a validated `MadnessPnoTensors` archive from flat row-major slices.
    pub fn from_arrays(
        e_nuc_core: f64,
        n_orb: usize,
        n_electrons: usize,
        methylated: bool,
        basis_origin: String,
        h1_pno: Vec<f64>,
        g2_pno_plabic: Vec<f64>,
    ) -> Result<Self, String> {
        let expected_h1 = n_orb
            .checked_mul(n_orb)
            .ok_or_else(|| "n_orb^2 overflow".to_string())?;
        let expected_g2 = expected_h1
            .checked_mul(expected_h1)
            .ok_or_else(|| "n_orb^4 overflow".to_string())?;
        if h1_pno.len() != expected_h1 {
            return Err(format!(
                "h1_pno length {} != n_orb^2 ({expected_h1})",
                h1_pno.len()
            ));
        }
        if g2_pno_plabic.len() != expected_g2 {
            return Err(format!(
                "g2_pno_plabic length {} != n_orb^4 ({expected_g2})",
                g2_pno_plabic.len()
            ));
        }
        Ok(Self {
            e_nuc_core,
            n_orb,
            n_electrons,
            methylated,
            basis_origin,
            artifact_sha256: String::new(),
            h1_pno,
            g2_pno_plabic,
        })
    }

    /// Packs `[e_nuc_core, n_orb, n_electrons, methylated, h1_pno..., g2_pno_plabic...]`
    /// into a contiguous little-endian `f64` buffer for columnar Vortex/Arrow storage.
    pub fn pack_f64_column(&self) -> Vec<f64> {
        let mut out = Vec::with_capacity(4 + self.h1_pno.len() + self.g2_pno_plabic.len());
        out.push(self.e_nuc_core);
        out.push(self.n_orb as f64);
        out.push(self.n_electrons as f64);
        out.push(if self.methylated { 1.0 } else { 0.0 });
        out.extend_from_slice(&self.h1_pno);
        out.extend_from_slice(&self.g2_pno_plabic);
        out
    }

    /// Unpacks a contiguous `f64` buffer written by `pack_f64_column`.
    pub fn unpack_f64_column(values: &[f64], basis_origin: String) -> Result<Self, String> {
        if values.len() < 4 {
            return Err("vortex f64 column has fewer than 4 header entries".into());
        }
        let e_nuc_core = values[0];
        let n_orb = values[1].round() as usize;
        let n_electrons = values[2].round() as usize;
        let methylated = values[3] > 0.5;
        let h1_len = n_orb
            .checked_mul(n_orb)
            .ok_or_else(|| "n_orb^2 overflow".to_string())?;
        let g2_len = h1_len
            .checked_mul(h1_len)
            .ok_or_else(|| "n_orb^4 overflow".to_string())?;
        let expected_total = 4 + h1_len + g2_len;
        if values.len() != expected_total {
            return Err(format!(
                "vortex column length {} != expected {expected_total} for n_orb={n_orb}",
                values.len()
            ));
        }
        let h1_pno = values[4..4 + h1_len].to_vec();
        let g2_pno_plabic = values[4 + h1_len..expected_total].to_vec();
        Self::from_arrays(
            e_nuc_core,
            n_orb,
            n_electrons,
            methylated,
            basis_origin,
            h1_pno,
            g2_pno_plabic,
        )
    }

    /// Computes maximum Hermitian asymmetry `max_{p,q} |h1[p,q] - h1[q,p]|`.
    pub fn h1_hermiticity_error(&self) -> f64 {
        let mut max_err = 0.0_f64;
        for p in 0..self.n_orb {
            for q in (p + 1)..self.n_orb {
                let d = (self.h1_pno[p * self.n_orb + q] - self.h1_pno[q * self.n_orb + p]).abs();
                if d > max_err {
                    max_err = d;
                }
            }
        }
        max_err
    }

    /// Loads a `MADNESS MRA-PNO` HDF5 archive (`.h5`) using pure-Rust `hdf5-pure` and verifies
    /// its SHA-256 digest when `expected_sha256` is supplied.
    #[cfg(feature = "hdf5")]
    pub fn open_hdf5<P: AsRef<Path>>(
        path: P,
        expected_sha256: Option<&str>,
    ) -> Result<Self, String> {
        use hdf5_pure::{AttrValue, File};
        use sha2::{Digest, Sha256};
        use std::io::Read;

        let path = path.as_ref();
        let mut raw_file =
            std::fs::File::open(path).map_err(|e| format!("failed to open {}: {e}", path.display()))?;
        let mut hasher = Sha256::new();
        let mut buf = [0u8; 8192];
        loop {
            let n = raw_file
                .read(&mut buf)
                .map_err(|e| format!("failed to hash {}: {e}", path.display()))?;
            if n == 0 {
                break;
            }
            hasher.update(&buf[..n]);
        }
        let sha_hex = format!("{:x}", hasher.finalize());
        if let Some(expected) = expected_sha256 {
            let expected = expected.strip_prefix("sha256:").unwrap_or(expected);
            if !expected.eq_ignore_ascii_case(&sha_hex) {
                return Err(format!(
                    "HDF5 SHA-256 mismatch: expected {expected}, got {sha_hex}"
                ));
            }
        }

        let file = File::open(path).map_err(|e| format!("hdf5-pure open error: {e}"))?;
        let attrs = file
            .root()
            .attrs()
            .map_err(|e| format!("hdf5-pure attrs error: {e}"))?;

        let basis_origin = match attrs.get("basis_origin") {
            Some(AttrValue::String(s)) => s.clone(),
            _ => "madness-mra-pno-hdf5".to_string(),
        };
        let methylated = match attrs.get("methylated") {
            Some(AttrValue::I64(v)) => *v != 0,
            Some(AttrValue::U64(v)) => *v != 0,
            Some(AttrValue::F64(v)) => *v > 0.5,
            _ => false,
        };

        let h1_ds = file
            .dataset("h1_pno")
            .map_err(|e| format!("missing dataset h1_pno: {e}"))?;
        let h1_shape = h1_ds
            .shape()
            .map_err(|e| format!("h1_pno shape error: {e}"))?;
        if h1_shape.len() != 2 || h1_shape[0] != h1_shape[1] {
            return Err(format!(
                "h1_pno must be square 2D [M, M], got {h1_shape:?}"
            ));
        }
        let n_orb = h1_shape[0] as usize;
        let h1_pno = h1_ds
            .read_f64()
            .map_err(|e| format!("h1_pno read_f64 error: {e}"))?;

        let g2_ds = file
            .dataset("g2_pno_plabic")
            .map_err(|e| format!("missing dataset g2_pno_plabic: {e}"))?;
        let g2_shape = g2_ds
            .shape()
            .map_err(|e| format!("g2_pno_plabic shape error: {e}"))?;
        let expected_g2_shape = vec![n_orb as u64; 4];
        if g2_shape != expected_g2_shape {
            return Err(format!(
                "g2_pno_plabic shape {g2_shape:?} != expected {expected_g2_shape:?}"
            ));
        }
        let g2_pno_plabic = g2_ds
            .read_f64()
            .map_err(|e| format!("g2_pno_plabic read_f64 error: {e}"))?;

        let e_nuc_core = if let Ok(e_ds) = file.dataset("e_nuc_core") {
            let vals = e_ds
                .read_f64()
                .map_err(|e| format!("e_nuc_core read_f64 error: {e}"))?;
            *vals
                .first()
                .ok_or_else(|| "e_nuc_core dataset is empty".to_string())?
        } else if let Some(AttrValue::F64(v)) = attrs.get("e_nuc_core") {
            *v
        } else {
            return Err("missing e_nuc_core dataset or root attribute".into());
        };

        let n_electrons = match attrs.get("n_electrons") {
            Some(AttrValue::I64(v)) if *v >= 0 => *v as usize,
            Some(AttrValue::U64(v)) => *v as usize,
            Some(AttrValue::F64(v)) if *v >= 0.0 => v.round() as usize,
            _ => n_orb,
        };

        let mut out = Self::from_arrays(
            e_nuc_core,
            n_orb,
            n_electrons,
            methylated,
            basis_origin,
            h1_pno,
            g2_pno_plabic,
        )?;
        out.artifact_sha256 = sha_hex;
        Ok(out)
    }

    #[cfg(not(feature = "hdf5"))]
    pub fn open_hdf5<P: AsRef<Path>>(
        _path: P,
        _expected_sha256: Option<&str>,
    ) -> Result<Self, String> {
        Err("signals-numerical-adapter built without `hdf5` feature".into())
    }

    /// Exports packed MRA-PNO tensors to a compressed columnar `.vortex` file (Arrow-interoperable).
    #[cfg(feature = "vortex")]
    pub fn write_vortex<P: AsRef<Path>>(&self, path: P) -> Result<usize, String> {
        use vortex::VortexSessionDefault;
        use vortex::array::IntoArray;
        use vortex::array::arrays::PrimitiveArray;
        use vortex::array::validity::Validity;
        use vortex::file::WriteOptionsSessionExt;
        use vortex::io::session::RuntimeSessionExt;
        use vortex::session::VortexSession;

        let path = path.as_ref().to_path_buf();
        let values = self.pack_f64_column();
        let count = values.len();
        let runtime = tokio::runtime::Runtime::new()
            .map_err(|e| format!("tokio runtime error: {e}"))?;
        runtime.block_on(async {
            let session = VortexSession::default().with_tokio();
            let array = PrimitiveArray::new(values, Validity::NonNullable);
            let writer = tokio::fs::File::create(&path)
                .await
                .map_err(|e| format!("failed to create {}: {e}", path.display()))?;
            session
                .write_options()
                .write(writer, array.into_array().to_array_stream())
                .await
                .map_err(|e| format!("vortex write error: {e}"))?;
            Ok::<(), String>(())
        })?;
        Ok(count)
    }

    #[cfg(not(feature = "vortex"))]
    pub fn write_vortex<P: AsRef<Path>>(&self, _path: P) -> Result<usize, String> {
        Err("signals-numerical-adapter built without `vortex` feature".into())
    }

    /// Reads packed MRA-PNO tensors from a `.vortex` columnar file and unpacks into `MadnessPnoTensors`.
    #[cfg(feature = "vortex")]
    pub fn open_vortex<P: AsRef<Path>>(path: P) -> Result<Self, String> {
        use vortex::VortexSessionDefault;
        use vortex::array::arrays::PrimitiveArray;
        use vortex::array::stream::ArrayStreamExt;
        use vortex::array::VortexSessionExecute;
        use vortex::buffer::ByteBuffer;
        use vortex::file::OpenOptionsSessionExt;
        use vortex::session::VortexSession;

        let path = path.as_ref();
        let bytes = std::fs::read(path)
            .map_err(|e| format!("failed to read {}: {e}", path.display()))?;
        let runtime = tokio::runtime::Runtime::new()
            .map_err(|e| format!("tokio runtime error: {e}"))?;
        let values: Vec<f64> = runtime.block_on(async {
            let session = VortexSession::default();
            let file = session
                .open_options()
                .open_buffer(ByteBuffer::from(bytes))
                .map_err(|e| format!("vortex open error: {e}"))?;
            let decoded = file
                .scan()
                .map_err(|e| format!("vortex scan error: {e}"))?
                .into_array_stream()
                .map_err(|e| format!("vortex stream error: {e}"))?
                .read_all()
                .await
                .map_err(|e| format!("vortex read_all error: {e}"))?;
            let prim = decoded
                .execute::<PrimitiveArray>(&mut session.create_execution_ctx())
                .map_err(|e| format!("vortex canonicalization error: {e}"))?;
            Ok::<Vec<f64>, String>(prim.as_slice::<f64>().to_vec())
        })?;
        Self::unpack_f64_column(&values, "madness-mra-pno-vortex".to_string())
    }

    #[cfg(not(feature = "vortex"))]
    pub fn open_vortex<P: AsRef<Path>>(_path: P) -> Result<Self, String> {
        Err("signals-numerical-adapter built without `vortex` feature".into())
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl MadnessPnoTensors {
    #[new]
    fn py_new(
        e_nuc_core: f64,
        n_orb: usize,
        n_electrons: usize,
        methylated: bool,
        basis_origin: String,
        h1_pno: Vec<f64>,
        g2_pno_plabic: Vec<f64>,
    ) -> PyResult<Self> {
        Self::from_arrays(
            e_nuc_core,
            n_orb,
            n_electrons,
            methylated,
            basis_origin,
            h1_pno,
            g2_pno_plabic,
        )
        .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[staticmethod]
    #[pyo3(signature = (path, expected_sha256=None))]
    fn open_hdf5_py(path: String, expected_sha256: Option<String>) -> PyResult<Self> {
        Self::open_hdf5(path, expected_sha256.as_deref())
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    fn write_vortex_py(&self, path: String) -> PyResult<usize> {
        self.write_vortex(path)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[staticmethod]
    fn open_vortex_py(path: String) -> PyResult<Self> {
        Self::open_vortex(path).map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[getter]
    fn e_nuc_core(&self) -> f64 {
        self.e_nuc_core
    }
    #[getter]
    fn n_orb(&self) -> usize {
        self.n_orb
    }
    #[getter]
    fn n_electrons(&self) -> usize {
        self.n_electrons
    }
    #[getter]
    fn methylated(&self) -> bool {
        self.methylated
    }
    #[getter]
    fn basis_origin(&self) -> String {
        self.basis_origin.clone()
    }
    #[getter]
    fn artifact_sha256(&self) -> String {
        self.artifact_sha256.clone()
    }
    #[getter]
    fn h1_pno(&self) -> Vec<f64> {
        self.h1_pno.clone()
    }
    #[getter]
    fn g2_pno_plabic(&self) -> Vec<f64> {
        self.g2_pno_plabic.clone()
    }
    fn h1_hermiticity_error_py(&self) -> f64 {
        self.h1_hermiticity_error()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_tensors() -> MadnessPnoTensors {
        let n_orb = 4;
        let mut h1 = vec![0.0; n_orb * n_orb];
        for p in 0..n_orb {
            h1[p * n_orb + p] = -1.2 + 0.35 * (p as f64);
            if p + 1 < n_orb {
                h1[p * n_orb + (p + 1)] = 0.05;
                h1[(p + 1) * n_orb + p] = 0.05;
            }
        }
        let mut g2 = vec![0.0; n_orb * n_orb * n_orb * n_orb];
        for p in 0..n_orb {
            g2[((p * n_orb + p) * n_orb + p) * n_orb + p] = 0.42 - 0.03 * (p as f64);
        }
        MadnessPnoTensors::from_arrays(
            -1842.3105,
            n_orb,
            4,
            false,
            "unit-test-mra-pno".to_string(),
            h1,
            g2,
        )
        .unwrap()
    }

    #[test]
    fn test_pack_unpack_roundtrip() {
        let orig = sample_tensors();
        assert!(orig.h1_hermiticity_error() < 1e-15);
        let packed = orig.pack_f64_column();
        let unpacked = MadnessPnoTensors::unpack_f64_column(&packed, orig.basis_origin.clone()).unwrap();
        assert_eq!(unpacked.e_nuc_core, orig.e_nuc_core);
        assert_eq!(unpacked.n_orb, orig.n_orb);
        assert_eq!(unpacked.n_electrons, orig.n_electrons);
        assert_eq!(unpacked.methylated, orig.methylated);
        assert_eq!(unpacked.h1_pno, orig.h1_pno);
        assert_eq!(unpacked.g2_pno_plabic, orig.g2_pno_plabic);

        // Error branches: bad lengths & short/corrupt column
        assert!(MadnessPnoTensors::from_arrays(0.0, 2, 2, false, "x".into(), vec![0.0; 3], vec![0.0; 16]).is_err());
        assert!(MadnessPnoTensors::from_arrays(0.0, 2, 2, false, "x".into(), vec![0.0; 4], vec![0.0; 15]).is_err());
        assert!(MadnessPnoTensors::unpack_f64_column(&[1.0, 2.0], "x".into()).is_err());
        assert!(MadnessPnoTensors::unpack_f64_column(&[0.0, 2.0, 2.0, 0.0, 1.0], "x".into()).is_err());
        assert!(MadnessPnoTensors::open_hdf5("/nonexistent/file.h5", None).is_err());
    }

    #[cfg(feature = "vortex")]
    #[test]
    fn test_vortex_file_roundtrip() {
        let orig = sample_tensors();
        let out_dir = tempfile::tempdir().unwrap();
        let vtx_path = out_dir.path().join("test_madness_pno_roundtrip.vortex");
        let n_vals = orig.write_vortex(&vtx_path).unwrap();
        assert_eq!(n_vals, 4 + 16 + 256);

        let loaded = MadnessPnoTensors::open_vortex(&vtx_path).unwrap();
        assert_eq!(loaded.e_nuc_core, orig.e_nuc_core);
        assert_eq!(loaded.n_orb, orig.n_orb);
        assert_eq!(loaded.n_electrons, orig.n_electrons);
        assert_eq!(loaded.h1_pno, orig.h1_pno);
        assert_eq!(loaded.g2_pno_plabic, orig.g2_pno_plabic);
    }
}
