"""
Parity, scaling, and I/O tests for:
  1. Native Rust/PyO3 `RustGrQscGRN` vs Python `GrQscGRN` / `EpigeneticGrQscGRN`
     on the real 28,208-cell `cailab-tamu/QuantumGRN` human lymphoblastoid dataset
     and on large n=250 Perturb-seq synthetic matrices.
  2. Live `MADNESS MRA-PNO` HDF5 (`hdf5-pure` + SHA-256 + `h5py`) and columnar
     Vortex/Arrow (`.vortex`) tensor I/O for `BIO-QCI-03`.
"""
import hashlib
from pathlib import Path

import numpy as np
import pytest

import signals_numerical_adapter as sna
from sustainablefactory.bio.gr_qscgrn import GrQscGRN
from sustainablefactory.bio.gr_qscgrn_epigenetic import EpigeneticGrQscGRN
from sustainablefactory.bio.qci_gxc_zif268_benchmark import (
    build_synthetic_mra_pno_proxy,
    export_madness_pno_hdf5,
    load_madness_mra_pno_hdf5,
    load_madness_mra_pno_integrals,
    load_madness_mra_pno_vortex,
)

QUANTUMGRN_DATA = (
    Path(__file__).resolve().parent
    / "data"
    / "bio"
    / "quantumgrn"
    / "expr_matrix_pearsonresidual_7.txt"
)


def test_rust_gr_qscgrn_parity_on_real_28208_cell_quantumgrn():
    """Verifies RustGrQscGRN matches Python GrQscGRN on real 28,208-cell human data."""
    assert QUANTUMGRN_DATA.exists(), f"Missing dataset: {QUANTUMGRN_DATA}"

    df = GrQscGRN.load_quantumgrn_dataset(QUANTUMGRN_DATA)
    py_model = EpigeneticGrQscGRN(rank_k=4, l2_reg=1e-4, edge_threshold=0.15)
    py_theta = py_model.fit(df, n_qfim_steps=25, lr=0.08)

    rs_model = sna.bio.RustGrQscGRN(rank_k=4, l2_reg=1e-4, edge_threshold=0.15)
    rs_theta = np.asarray(
        rs_model.fit_quantumgrn_tsv_py(str(QUANTUMGRN_DATA), n_qfim_steps=25, lr=0.08),
        dtype=np.float64,
    )

    assert rs_model.n_active_cells == 24828  # 28,208 total cells minus 3,380 all-zero dropout cells
    assert rs_model.genes == py_model.genes
    assert np.allclose(rs_model.activation_ratios, py_model.activation_ratios, atol=1e-12)
    assert rs_model.stiefel_error_py() < 1e-12

    # Theta parity between Rust and Python (exact covariance eigendecomposition + QCI-OSID + QFIM)
    assert np.allclose(rs_theta, py_theta, atol=1e-6)

    # Canonical B-cell/plasma-cell mutual repression PRDM1 -| PAX5
    edge_map = {(s, t): w for s, t, w in rs_model.extract_edges_py()}
    assert edge_map[("PRDM1", "PAX5")] < -0.5
    assert edge_map[("PAX5", "PRDM1")] < -0.5

    # Epigenetic perturbation parity (neutral + repressing +1.15 kcal/mol)
    py_neutral = py_model.epigenetic_perturbation_jeffrey("IRF4", 0.0)
    rs_neutral = rs_model.epigenetic_perturbation_jeffrey_py("IRF4", 0.0)
    assert abs(rs_neutral.kd_ratio - 1.0) < 1e-12
    assert all(abs(v) < 1e-12 for v in rs_neutral.delta_expression.values())

    py_meth = py_model.epigenetic_perturbation_jeffrey("IRF4", 1.15)
    rs_meth = rs_model.epigenetic_perturbation_jeffrey_py("IRF4", 1.15)
    assert abs(rs_meth.kd_ratio - py_meth.kd_ratio) < 1e-10
    assert abs(rs_meth.occupancy_ratio - py_meth.occupancy_ratio) < 1e-10
    assert rs_meth.stiefel_error < 1e-12
    for g in py_model.genes:
        assert abs(rs_meth.delta_expression[g] - py_meth.delta_expression[g]) < 1e-6

    # Virtual knockout parity
    py_ko = py_model.virtual_knockout_jeffrey("PRDM1", efficiency=0.90)
    rs_ko = rs_model.virtual_knockout_jeffrey_py("PRDM1", efficiency=0.90)
    for g in py_model.genes:
        assert abs(rs_ko[g] - py_ko[g]) < 1e-6


def test_rust_gr_qscgrn_large_n250_scaling():
    """Verifies RustGrQscGRN handles n=250 genes via O(n^2 k) block subspace iteration."""
    rng = np.random.default_rng(7)
    n_cells, n_genes = 200, 250
    latents = rng.standard_normal((n_cells, 4))
    loadings = rng.standard_normal((4, n_genes))
    expr = latents @ loadings + 0.3 * rng.standard_normal((n_cells, n_genes))
    genes = [f"G{i}" for i in range(n_genes)]

    rs_model = sna.bio.RustGrQscGRN(rank_k=4, l2_reg=1e-4, edge_threshold=0.15)
    theta = np.asarray(
        rs_model.fit_matrix_py(genes, n_cells, expr.ravel().tolist(), n_qfim_steps=15, lr=0.08),
        dtype=np.float64,
    )
    assert theta.shape == (n_genes, n_genes)
    assert rs_model.stiefel_error_py() < 1e-12


def test_madness_mra_pno_hdf5_and_vortex_arrow_roundtrip(tmp_path):
    """
    Tests end-to-end BIO-QCI-03 tensor I/O across:
      - HDF5 export (`h5py`) -> Rust `hdf5-pure` loader (with SHA-256 verification)
      - HDF5 -> columnar Vortex/Arrow (`.vortex`) export -> Rust `vortex` loader
      - Auto-detection via `load_madness_mra_pno_integrals`.
    """
    ec_u, h1_u, g2_u = build_synthetic_mra_pno_proxy(methylated=False, n_orb=6)
    h5_path = export_madness_pno_hdf5(
        tmp_path / "mra_pno.h5",
        e_core=ec_u,
        h1=h1_u,
        g2=g2_u,
        n_electrons=6,
        methylated=False,
        basis_origin="madness-mra-pno-test-fixture",
    )
    expected_sha = hashlib.sha256(h5_path.read_bytes()).hexdigest()

    # 1. Load via Rust hdf5-pure with exact SHA-256 check
    ec_rs, h1_rs, g2_rs, meta_rs = load_madness_mra_pno_hdf5(
        h5_path, n_active_orb=6, expected_sha256=expected_sha, prefer_rust=True
    )
    assert meta_rs["loader"] == "rust-hdf5-pure"
    assert meta_rs["artifact_sha256"] == expected_sha
    assert meta_rs["n_electrons"] == 6
    assert meta_rs["methylated"] is False
    assert abs(ec_rs - ec_u) < 1e-12
    assert np.allclose(h1_rs, h1_u, atol=1e-12)
    assert np.allclose(g2_rs, g2_u, atol=1e-12)

    # 2. Verify SHA-256 mismatch is rejected by Rust hdf5-pure
    with pytest.raises(ValueError, match="SHA-256 mismatch"):
        sna.bio.MadnessPnoTensors.open_hdf5_py(str(h5_path), "0" * 64)

    # 3. Export to columnar Vortex/Arrow (.vortex) and reload via Rust vortex
    archive = sna.bio.MadnessPnoTensors.open_hdf5_py(str(h5_path), expected_sha)
    assert archive.h1_hermiticity_error_py() < 1e-15
    vtx_path = tmp_path / "mra_pno.vortex"
    n_vals = archive.write_vortex_py(str(vtx_path))
    assert n_vals == 4 + 6**2 + 6**4
    assert vtx_path.exists() and vtx_path.stat().st_size > 0

    ec_vx, h1_vx, g2_vx, meta_vx = load_madness_mra_pno_vortex(vtx_path, n_active_orb=6)
    assert meta_vx["loader"] == "rust-vortex-arrow"
    assert abs(ec_vx - ec_u) < 1e-12
    assert np.allclose(h1_vx, h1_u, atol=1e-12)
    assert np.allclose(g2_vx, g2_u, atol=1e-12)

    # 4. Auto-detecting loader supports both .h5 and .vortex files directly
    ec_a, h1_a, g2_a = load_madness_mra_pno_integrals(vtx_path, n_active_orb=6)
    assert abs(ec_a - ec_u) < 1e-12
    assert np.allclose(h1_a, h1_u, atol=1e-12)
    assert np.allclose(g2_a, g2_u, atol=1e-12)
