"""
Tri-language verification module (SymPy + 45-digit mpmath + Rust/PyO3 `signals_numerical_adapter`)
for `Signals.QuantumCausalInference` Section 17 (`MLGRU` + `QCI-NCM` + Quantum Jeffrey Kinematics +
Semantic GraphRAG + Tautological-Bundle KGC), `Signals.Pending.MlgruQciNcmPendingBoundary`, and
`docs/grassmannian-mlgru-qci-ncm-jeffrey-graphrag-kgc-paper.md`.
"""

from __future__ import annotations

from typing import Any

import mpmath as mp
import sympy as sp

import signals_numerical_adapter as sna


def verify_symbolic_mlgru_qci_ncm_identities() -> dict[str, bool]:
    """Symbolically verify MLGRU-Jeffrey, RoPE/KGC, VRC exclusion, and 4-level complexity laws."""
    f_t, h_prev, c_t, gamma_coh, x1, x2, s_taut = sp.symbols(
        "f_t h_prev c_t gamma_coh x1 x2 s_taut", real=True
    )
    cos_r, sin_r, a1, a2, k, frob_sq, sigma2 = sp.symbols(
        "cos_r sin_r a1 a2 k frob_sq sigma2", real=True
    )
    wA_re, wA_im, kgc_base = sp.symbols("wA_re wA_im kgc_base", real=True)

    # 1. MLGRU-Jeffrey innovation residual & idempotency
    h_next = f_t * h_prev + (1 - f_t) * c_t
    innovation_ok = sp.simplify((h_next - h_prev) - (1 - f_t) * (c_t - h_prev)) == 0
    idempotent_ok = sp.simplify(h_next.subs(c_t, h_prev) - h_prev) == 0

    # 2. Quantum Jeffrey-MLGRU GraphRAG decomposition
    q_jeffrey = h_next + gamma_coh * x1 * x2
    graphrag_ok = sp.simplify(s_taut * q_jeffrey - (s_taut * h_next + s_taut * gamma_coh * x1 * x2)) == 0

    # 3. RoPE fiber rotation norm preservation under cos^2 + sin^2 = 1
    u_rot_1 = cos_r * a1 - sin_r * a2
    u_rot_2 = sin_r * a1 + cos_r * a2
    norm_diff = sp.factor(u_rot_1**2 + u_rot_2**2 - (a1**2 + a2**2))
    rope_norm_ok = sp.simplify(norm_diff.subs(cos_r**2 + sin_r**2, 1)) == 0

    # 4. Tautological-Bundle KGC zero Grassmann chordal penalty at exact subspace match (frob_sq = k)
    chordal_sq = k - frob_sq
    kgc_match_ok = sp.simplify(chordal_sq.subs(frob_sq, k)) == 0

    # 5. Destructive VRC Plucker constraint exclusion at wB = -wA (x_X = -1)
    wB_re, wB_im = sp.symbols("wB_re wB_im", real=True)
    coh_prob = (
        (wA_re**2 + wA_im**2)
        + (wB_re**2 + wB_im**2)
        + 2 * (wA_re * wB_re + wA_im * wB_im)
    )
    vrc_destructive_ok = (
        sp.simplify((kgc_base * coh_prob).subs({wB_re: -wA_re, wB_im: -wA_im})) == 0
    )

    # 6. Exact 4-level MLGRU-NCM vs 128-step DLM symbolic ratio on (16, 32, 64, 128), d=64
    dlm_ops = sp.Integer(128) * sp.Integer(128) ** 2 * sp.Integer(64)
    mlgru_ops = (sp.Integer(16) + 32 + 64 + 128) * (4 * sp.Integer(64))
    ratio_ok = sp.Rational(dlm_ops, mlgru_ops) == sp.Rational(32768, 15)

    # 7. Parallel-scan associative composition: p3 o (p2 o p1) == (p3 o p2) o p1
    f1, c1p, f2, c2p, f3, c3p = sp.symbols("f1 c1p f2 c2p f3 c3p", real=True)

    def scan_comp(b, a):
        return (b[0] * a[0], b[0] * a[1] + b[1])

    lhs = scan_comp((f3, c3p), scan_comp((f2, c2p), (f1, c1p)))
    rhs = scan_comp(scan_comp((f3, c3p), (f2, c2p)), (f1, c1p))
    scan_assoc_ok = (
        sp.simplify(lhs[0] - rhs[0]) == 0 and sp.simplify(lhs[1] - rhs[1]) == 0
    )

    return {
        "mlgru_jeffrey_innovation_ok": innovation_ok,
        "mlgru_jeffrey_idempotent_ok": idempotent_ok,
        "mlgru_qci_graphrag_ok": graphrag_ok,
        "rope_fiber_norm_ok": rope_norm_ok,
        "kgc_chordal_match_ok": kgc_match_ok,
        "vrc_destructive_kgc_exclusion_ok": vrc_destructive_ok,
        "mlgru_ncm_4level_dlm_ratio_ok": ratio_ok,
        "mlgru_parallel_scan_assoc_ok": scan_assoc_ok,
    }


def audit_mlgru_qci_ncm_high_precision(dps: int = 45) -> dict[str, Any]:
    """Cross-check Rust/PyO3 `signals_numerical_adapter` against 45-digit mpmath."""
    mp.mp.dps = dps
    rust_bench = sna.py_audit_mlgru_qci_ncm_benchmarks()

    mp_bits = mp.log(3, 2)
    mp_train_mem = (mp.mpf("82") - mp.mpf("32")) / mp.mpf("82")
    mp_inf_mem = mp.mpf("48.5") / mp.mpf("4.19")
    mp_latency = mp.mpf("3183") / mp.mpf("695")
    mp_loihi_tp = mp.mpf("71.3") / mp.mpf("13.4")
    mp_loihi_en = mp.mpf("791") / mp.mpf("59")
    mp_op_ratio = mp.mpf("32768") / mp.mpf("15")
    mp_active_ratio = mp_op_ratio / mp.mpf("0.65")

    return {
        "rust_bench": rust_bench,
        "bits_diff": float(abs(mp_bits - mp.mpf(repr(rust_bench["ternary_bits_per_weight"])))),
        "train_mem_diff": float(
            abs(mp_train_mem - mp.mpf(repr(rust_bench["gpu_1_3b_train_mem_reduction_frac"])))
        ),
        "inf_mem_diff": float(
            abs(mp_inf_mem - mp.mpf(repr(rust_bench["bitblas_13b_inf_mem_ratio"])))
        ),
        "latency_diff": float(
            abs(mp_latency - mp.mpf(repr(rust_bench["bitblas_13b_latency_speedup"])))
        ),
        "loihi_tp_diff": float(
            abs(mp_loihi_tp - mp.mpf(repr(rust_bench["loihi2_1chip_vs_qwen2_throughput_ratio"])))
        ),
        "loihi_en_diff": float(
            abs(mp_loihi_en - mp.mpf(repr(rust_bench["loihi2_1chip_vs_qwen2_energy_ratio"])))
        ),
        "op_ratio_diff": float(
            abs(mp_op_ratio - mp.mpf(repr(rust_bench["mlgru_ncm_vs_dlm_op_ratio"])))
        ),
        "active_ratio_diff": float(
            abs(mp_active_ratio - mp.mpf(repr(rust_bench["mlgru_ncm_vs_dlm_active_op_ratio"])))
        ),
    }
