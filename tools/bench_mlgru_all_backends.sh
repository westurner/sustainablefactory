#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

PYTHON_BIN="${PYTHON:-python3}"
if [ -x /home/appuser/.venv/bin/python3 ]; then
  PYTHON_BIN="/home/appuser/.venv/bin/python3"
fi

echo "=== 1. CubeCL GPU Vulkan (SPIR-V) + WebGPU/wgpu (WGSL) on GPU ==="
cargo run --manifest-path src/signals/mlgru_cubecl_bench/Cargo.toml --release

if [ "${ENABLE_CUBECL_CPU:-0}" = "1" ]; then
  echo "=== 1b. CubeCL CPU (CpuRuntime, --features cpu) ==="
  cargo run --manifest-path src/signals/mlgru_cubecl_bench/Cargo.toml --release --features cpu
fi

if [ "${ENABLE_CUBECL_CUDA:-0}" = "1" ]; then
  echo "=== 1c. CubeCL GPU CUDA (CudaRuntime, --features cuda) ==="
  cargo run --manifest-path src/signals/mlgru_cubecl_bench/Cargo.toml --release --features cuda
fi

echo "=== 2. x86-64 AVX2 4-Row & 2-Bit Packed CPU Benchmarks ==="
"$PYTHON_BIN" -c "
import signals_numerical_adapter as sna
for d in [64, 256, 1024]:
    r = sna.py_benchmark_mlgru_qci_ncm_arch(d, 20000)
    print(f'd={d}: avx2_vs_dense={r[\"arch_simd_vs_dense_speedup\"]:.2f}x packed_2bit_vs_dense={r[\"packed_2bit_vs_dense_matvec_speedup\"]:.2f}x 4lvl_mlgru_vs_ncm_attn={r[\"qci_ncm_mlgru_vs_ncm_attn_speedup\"]:.2f}x')
"

QWEN_GGUF=".tmp/models/Qwen3.5-0.8B-GGUF/Qwen3.5-0.8B-Q4_0.gguf"
if [ -f "$QWEN_GGUF" ]; then
  echo "=== 3. Qwen3.5-0.8B-Q4_0.gguf (Rust/PyO3 AVX2 1t, 8t, 16t) ==="
  "$PYTHON_BIN" -c "
import signals_numerical_adapter as sna
for nt in [1, 8, 16]:
    r = sna.py_host_gguf_mlgru('$QWEN_GGUF', None, nt)
    print(f'threads={nt:2d}: steady_state={r[\"steady_state_tok_per_s\"]:.2f} tok/s compression_vs_bf16={r[\"compression_vs_bf16\"]:.2f}x err={r[\"max_abs_err_vs_ref\"]:.2e}')
"
fi

if [ -x ".tmp/llama.cpp/build/bin/llama-bench" ] && [ -f "$QWEN_GGUF" ]; then
  echo "=== 4. llama.cpp llama-bench CPU Baseline (1t, 16t) ==="
  .tmp/llama.cpp/build/bin/llama-bench -m "$QWEN_GGUF" -t 1,16 -p 128 -n 64 -r 2
fi
