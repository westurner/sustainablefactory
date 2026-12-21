"""
Parametrized tri-language validation suite (SymPy + 45-digit mpmath + Rust/PyO3
`signals_numerical_adapter`) for `MLGRU` + `QCI-NCM` + Quantum Jeffrey Kinematics +
Semantic GraphRAG + Tautological-Bundle KGC (`Nature Computational Science`, 2026,
`s43588-026-01089-4`, and `arXiv:2610.14162`).
"""

from __future__ import annotations

import math
import pytest
import signals_numerical_adapter as sna

from sustainablefactory.mlgru_qci_ncm import (
    audit_mlgru_qci_ncm_high_precision,
    benchmark_mlgru_hosting_and_causalbench,
    verify_symbolic_mlgru_qci_ncm_identities,
)


def test_symbolic_mlgru_qci_ncm_identities() -> None:
    sym_res = verify_symbolic_mlgru_qci_ncm_identities()
    assert len(sym_res) == 8
    assert all(sym_res.values()), f"Failed symbolic checks: {sym_res}"


@pytest.mark.parametrize(
    "x,w_f,b_f,w_c,b_c,w_g,b_g,w_o,b_o,h_prev",
    [
        ([1.5, -0.5, 2.0, 0.75], [1, 0, -1, 1], 0.1, [1, 1, 0, -1], -0.2, [0, -1, 1, 1], 0.0, 1, 0.05, 0.4),
        ([0.0, 0.0, 0.0, 0.0], [1, -1, 1, 0], 0.0, [0, 0, 0, 0], 0.0, [1, 1, 1, 1], 0.5, -1, -0.1, 0.8),
        ([-2.0, 1.0, -0.5, 3.0], [-1, -1, 1, 0], -0.5, [1, 0, 1, -1], 0.3, [1, -1, 0, 1], 0.2, 0, 0.25, -0.6),
        ([0.25, 0.25, 0.25, 0.25], [1, 1, 1, 1], 1.0, [-1, -1, -1, -1], -1.0, [1, 0, -1, 0], -0.3, 1, 0.0, 0.0),
    ],
)
def test_mlgru_cell_jeffrey_convexity_and_output_gate(
    x: list[float],
    w_f: list[int],
    b_f: float,
    w_c: list[int],
    b_c: float,
    w_g: list[int],
    b_g: float,
    w_o: int,
    b_o: float,
    h_prev: float,
) -> None:
    res = sna.py_mlgru_full_cell_step(x, w_f, b_f, w_c, b_c, w_g, b_g, w_o, b_o, h_prev)
    f_t = res["f_t"]
    c_t = res["c_t"]
    h_t = res["h_t"]
    o_t = res["o_t"]

    assert 0.0 < f_t < 1.0
    # Exact Jeffrey innovation residual: h_t - h_prev = (1 - f_t) * (c_t - h_prev)
    assert math.isclose(h_t - h_prev, (1.0 - f_t) * (c_t - h_prev), rel_tol=0.0, abs_tol=1e-13)
    # Convex range preservation
    lo, hi = min(h_prev, c_t), max(h_prev, c_t)
    assert lo - 1e-14 <= h_t <= hi + 1e-14
    if w_o == 0:
        assert math.isclose(o_t, b_o, rel_tol=0.0, abs_tol=1e-15)


@pytest.mark.parametrize(
    "w_a,w_b,expect_zero",
    [
        ((0.7, -0.2), (-0.7, 0.2), True),
        ((1.2, 0.5), (-1.2, -0.5), True),
        ((0.7, -0.2), (0.7, -0.2), False),
        ((0.5, 0.0), (0.0, 0.5), False),
    ],
)
def test_mlgru_qci_ncm_graphrag_and_vrc_kgc_exclusion(
    w_a: tuple[float, float],
    w_b: tuple[float, float],
    expect_zero: bool,
) -> None:
    res = sna.py_mlgru_qci_ncm_graphrag_and_kgc(
        s_taut=0.85,
        f_t=0.6,
        h_prev=0.3,
        c_do=0.9,
        gamma_coh=0.25,
        x1=0.4,
        x2=0.5,
        k=2.0,
        frob_overlap_sq=2.0,
        u_h=(0.6, 0.8),
        cos_r=0.6,
        sin_r=0.8,
        u_t=(0.3, 0.4),
        sigma2=1.0,
        w_a_re=w_a[0],
        w_a_im=w_a[1],
        w_b_re=w_b[0],
        w_b_im=w_b[1],
    )
    expected_graphrag = 0.85 * (0.6 * 0.3 + 0.4 * 0.9 + 0.25 * 0.4 * 0.5)
    assert math.isclose(res["graphrag_score"], expected_graphrag, rel_tol=0.0, abs_tol=1e-14)
    assert res["kgc_base"] > 0.0
    if expect_zero:
        assert abs(res["kgc_coherent"]) < 1e-14
    else:
        assert res["kgc_coherent"] > 0.0


def test_mlgru_qci_ncm_literature_check_figures_high_precision() -> None:
    rep = audit_mlgru_qci_ncm_high_precision(dps=45)
    assert rep["bits_diff"] < 1e-14
    assert rep["train_mem_diff"] < 1e-14
    assert rep["inf_mem_diff"] < 1e-14
    assert rep["latency_diff"] < 1e-14
    assert rep["loihi_tp_diff"] < 1e-14
    assert rep["loihi_en_diff"] < 1e-14
    assert rep["op_ratio_diff"] < 1e-12
    assert rep["active_ratio_diff"] < 1e-12

    b = rep["rust_bench"]
    assert b["gpu_1_3b_train_mem_reduction_frac"] > 0.60
    assert b["bitblas_13b_inf_mem_ratio"] > 11.5
    assert b["bitblas_13b_latency_speedup"] > 4.5
    assert b["loihi2_1chip_vs_qwen2_throughput_ratio"] > 5.0
    assert b["loihi2_1chip_vs_qwen2_energy_ratio"] > 13.0
    assert b["nature_headline_throughput_ratio"] == 5.0
    assert b["nature_headline_energy_ratio"] == 28.0
    assert math.isclose(b["mlgru_ncm_vs_dlm_op_ratio"], 32768.0 / 15.0, rel_tol=0.0, abs_tol=1e-10)
    assert b["mlgru_ncm_vs_dlm_active_op_ratio"] > 3360.0


@pytest.mark.parametrize(
    "x,f_seq,c_seq,h_0",
    [
        ([1.0, -2.0, 0.5, 4.0], [0.8, 0.5, 0.9, 0.2], [0.2, -0.4, 0.7, 0.1], 0.3),
        ([0.1, 0.1, 0.1, 0.1], [0.95, 0.95, 0.95], [1.0, 1.0, 1.0], 0.0),
        ([-3.0, 1.5, -0.25], [0.1, 0.6, 0.4], [-0.5, 0.8, -0.2], 0.75),
    ],
)
def test_mlgru_rmsnorm_bitlinear_and_parallel_scan_equivalence(
    x: list[float],
    f_seq: list[float],
    c_seq: list[float],
    h_0: float,
) -> None:
    res = sna.py_mlgru_rmsnorm_and_parallel_scan(x, f_seq, c_seq, h_0)
    assert len(res["x_quantized"]) == len(x)
    assert len(res["scan_h"]) == len(f_seq)
    assert res["max_scan_seq_err"] < 1e-14


@pytest.mark.parametrize("l_seq,k_levels,d_model,t_dlm", [(128, 4, 64, 128), (512, 6, 128, 128), (1024, 8, 256, 256)])
def test_mlgru_hosting_conversion_benchmarks_and_beeline_kgc(
    l_seq: int,
    k_levels: int,
    d_model: int,
    t_dlm: int,
) -> None:
    rep = benchmark_mlgru_hosting_and_causalbench(l_seq, k_levels, d_model, t_dlm)
    b = rep["bench"]
    assert all(q in (-1, 0, 1) for q in b["w_q"])
    assert 0.0 < b["sparsity"] < 1.0
    assert b["mlgru_qci_ncm_nfe"] == k_levels
    assert b["mlgru_qci_ncm_nfe"] < b["ar_nfe"]
    assert b["mlgru_qci_ncm_vs_dlm_op_ratio"] > 1000.0
    assert math.isclose(rep["beeline_auroc"], 1.0, abs_tol=1e-12)
    assert math.isclose(rep["kgc_mrr"], 1.0, abs_tol=1e-12)
    assert math.isclose(rep["kgc_hits1"], 1.0, abs_tol=1e-12)
    assert math.isclose(rep["kgc_dir_acc"], 1.0, abs_tol=1e-12)


@pytest.mark.parametrize("d_model", [64, 256, 1024])
def test_mlgru_arch_x86_64_simd_accuracy_and_speedup(d_model: int) -> None:
    r = sna.py_benchmark_mlgru_qci_ncm_arch(d_model, 2000)
    assert r["max_arch_vs_scalar_err"] < 1e-12
    assert abs(r["vrc_destructive_residual"]) < 1e-15
    assert r["arch_simd_vs_dense_speedup"] > 1.5
    assert r["packed_2bit_vs_dense_matvec_speedup"] > 1.5
    assert r["packed_2bit_mem_bytes"] * 8 == r["bf16_mem_bytes"]
    assert r["qci_ncm_mlgru_vs_ncm_attn_speedup"] > 10.0


def test_mlgru_safetensors_x86_hosting_roundtrip(tmp_path) -> None:
    import numpy as np
    from sustainablefactory.mlgru_host import (
        host_safetensors_on_x86_mlgru,
        write_minimal_safetensors,
    )

    rng = np.random.default_rng(123)
    tensors = {
        "model.layers.0.self_attn.q_proj.weight": rng.normal(0.0, 0.05, (64, 64)).astype(np.float32),
        "model.layers.0.mlp.gate_proj.weight": rng.normal(0.0, 0.05, (128, 64)).astype(np.float32),
        "model.layers.0.mlp.down_proj.weight": rng.normal(0.0, 0.05, (64, 128)).astype(np.float32),
    }
    (tmp_path / "config.json").write_text(
        '{"model_type": "llama", "hidden_size": 64, "num_hidden_layers": 1}',
        encoding="utf-8",
    )
    write_minimal_safetensors(tmp_path / "model.safetensors", tensors)
    rep = host_safetensors_on_x86_mlgru(tmp_path)
    assert rep["n_layers_benchmarked"] == 3
    assert math.isclose(rep["compression_ratio"], 8.0, rel_tol=0.0, abs_tol=1e-12)
    assert 0.25 < rep["mean_sparsity"] < 0.45
    assert rep["mean_cosine_sim"] > 0.75
    assert rep["max_abs_err_vs_ref"] < 1e-4
