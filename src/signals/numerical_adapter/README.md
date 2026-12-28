# `signals-numerical-adapter`

Native Rust/PyO3/WASM numerical boundary for the Lean 4 `Signals` library: hybrid MNA/quantum circuit simulation, 3D thermo-magnetic/fusion/wakefield reactors, FDTD/Maxwell-Bloch/time crystals, nanolithography KiCad/GDSII/`.kicad_vol` CAD generation, multi-array Hubble/JWST/NGR imaging & cosmic-ray analysis, and HDF5/Vortex/Arrow scientific data export.

## Links

- **Source:** https://github.com/westurner/sustainablefactory/tree/main/src/signals/numerical_adapter
- **Docs:**
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-signals-simultr-unified-platform-paper.md
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md
  - https://github.com/westurner/sustainablefactory/blob/main/src/signals/numerical_adapter/docs/RUST_NUMERICAL_ADAPTER_SPEC.md

## Features

| Feature | Purpose |
| :--- | :--- |
| *(default)* | Pure-Rust numerical kernels (`multi_array_imaging`, `grassmannian_circuit_sim`, `welding_3d`, `fusion_reactor_3d`, `wakefield_reactor`, `time_crystals`, `superradiance`, `carbon_qc_tc`, `lhat`, `dft_plabic_vrc`, `tequila_simulator`, `cannon_mask_cad`, etc.) |
| `cylinder` | Enables `memmap2` + `rayon` and the `cylinder-ftle` binary |
| `hdf5` | Enables `hdf5-pure` + `sha2` for PDEBench/HDF5 ingestion |
| `jhtdb` | Enables `hdf5-pure` + `rayon` + `sha2` and the `jhtdb-ftle` binary |
| `vortex` | Enables `tokio` + `vortex` (files + zstd) and `jhtdb-vortex-export` (with `jhtdb`) |
| `python` | Enables `pyo3` + `rayon` bindings |
| `extension-module` | Builds the Python wheel (`maturin develop --release --features extension-module`) |
| `soapy` | Enables optional `soapysdr` RF capture support; requires SoapySDR development headers and `pkg-config` (e.g. `apt-get install libsoapysdr-dev pkg-config` on Debian/Ubuntu) |

## Install (from source)

```bash
git clone https://github.com/westurner/sustainablefactory.git
cd sustainablefactory

# Build Rust library and default binaries
cargo build --release --manifest-path src/signals/numerical_adapter/Cargo.toml

# Or install the Python/PyO3 wheel
VIRTUAL_ENV=/path/to/venv maturin develop --release \
  --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features extension-module
```

## Usage

```bash
# Default self-check binary
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml --bin signals-numerical-adapter

# KiCad / GDSII / .kicad_vol / CBOM nanolithography generator
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml --bin cannon-mask-cad -- --help
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml --bin cannon-mask-cad -- \
  --out-dir .tmp/cad_out --forward-pitch --export-riscv-all --export-semi-dirac-all

# Cylinder-wake FTLE analyzer (--features cylinder)
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features cylinder --bin cylinder-ftle -- \
  --input <cylinder.bin> --output .tmp/cylinder_ftle.json [--start-frame 0] [--frame-count 10]

# JHTDB cutout FTLE analyzer (--features jhtdb)
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features jhtdb --bin jhtdb-ftle -- \
  --input <cutout.h5> --output .tmp/jhtdb_ftle.json [--substeps 2] [--spatial-stride 1]

# JHTDB HDF5 -> Vortex exporter (--features "jhtdb vortex")
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features "jhtdb vortex" --bin jhtdb-vortex-export -- \
  --input <cutout.h5> --output .tmp/jhtdb.vortex --manifest .tmp/jhtdb_manifest.json

# Run tests
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --all-targets

# Run SDR tests without hardware (requires the native SoapySDR development package)
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --features soapy --lib atsc::sdr::tests
```

## Contributing

Issues and pull requests are welcome at https://github.com/westurner/sustainablefactory. Run `cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml` and `git diff --check` before submitting. Keep Lean 4 proofs in `src/signals/Signals/` and empirical/hardware caveats in `Signals.Pending`.

## License

Licensed under the Apache License, Version 2.0 (`Apache-2.0`).

## Citations

### This Package

```bibtex
@software{turner2026signals_numerical_adapter,
  author  = {Turner, Wes},
  title   = {signals-numerical-adapter: Native Rust/PyO3/WASM numerical boundary for the Lean 4 Signals library},
  year    = {2026},
  url     = {https://github.com/westurner/sustainablefactory/tree/main/src/signals/numerical_adapter},
  license = {Apache-2.0}
}
```

### Packages & Methods Implemented

```bibtex
@software{pyo3,
  author = {{PyO3 Project Contributors}},
  title  = {PyO3: Rust bindings for the Python interpreter},
  url    = {https://github.com/PyO3/pyo3}
}

@software{vortex_format,
  author = {{Vortex Developers}},
  title  = {Vortex: An extensible, state-of-the-art columnar file format},
  url    = {https://github.com/vortex-data/vortex}
}

@article{haller2015lcs,
  author  = {Haller, George},
  title   = {Lagrangian Coherent Structures},
  journal = {Annual Review of Fluid Mechanics},
  volume  = {47},
  pages   = {137--162},
  year    = {2015},
  doi     = {10.1146/annurev-fluid-010313-141322}
}

@article{christensen1976silicon,
  author  = {Christensen, O.},
  title   = {Quantum efficiency of the internal photoelectric effect in silicon and germanium},
  journal = {Journal of Applied Physics},
  volume  = {47},
  pages   = {689--695},
  year    = {1976},
  doi     = {10.1063/1.322635}
}
```
