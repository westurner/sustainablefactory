#!/usr/bin/env python3
"""
Download & benchmark all 5 large 24B-32B model variants sequentially into `.tmp/models/`:
  1. Mistral-Small-3.2-24B-Instruct-2506-Q4_0.gguf (12.57 GiB)
  2. Qwen3.8-27B-Q4_0.gguf (14.95 GiB)
  3. gemma-4-31B-it-Q4_0.gguf (16.15 GiB)
  4. Qwen3-32B-Q4_0.gguf (17.42 GiB)
  5. google/gemma-4-31B-it safetensors (58.26 GiB across 2 shards)

Measures:
  - Rust/PyO3 2-bit PackedTernaryMatrix AVX2 (16 threads) + Base-3 1.60-bit + 3-iter Lloyd-Max PTQ
  - llama.cpp llama-bench CPU baseline (16 threads) where GGUF is used
Saves JSON results to `.tmp/large_models_bench_report.json` and deletes each large file after benchmarking
unless `--keep` is passed (requires ~63 GB peak sequential or ~129 GB if `--keep` is used).
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

import signals_numerical_adapter as sna

REPO_ROOT = Path(__file__).resolve().parent.parent
MODELS_DIR = REPO_ROOT / ".tmp" / "models"
LLAMA_BENCH = REPO_ROOT / ".tmp" / "llama.cpp" / "build" / "bin" / "llama-bench"

GGUF_TARGETS = [
    (
        "Mistral-Small-3.2-24B-Q4_0",
        "https://huggingface.co/unsloth/Mistral-Small-3.2-24B-Instruct-2506-GGUF/resolve/main/Mistral-Small-3.2-24B-Instruct-2506-Q4_0.gguf",
    ),
    (
        "Qwen3.8-27B-Q4_0",
        "https://huggingface.co/unsloth/Qwen3.8-27B-GGUF/resolve/main/Qwen3.8-27B-Q4_0.gguf",
    ),
    (
        "Gemma-4-31B-Q4_0",
        "https://huggingface.co/unsloth/gemma-4-31B-it-GGUF/resolve/main/gemma-4-31B-it-Q4_0.gguf",
    ),
    (
        "Qwen3-32B-Q4_0",
        "https://huggingface.co/unsloth/Qwen3-32B-GGUF/resolve/main/Qwen3-32B-Q4_0.gguf",
    ),
]

GEMMA4_SAFETENSORS = [
    ("config.json", "https://huggingface.co/google/gemma-4-31B-it/resolve/main/config.json"),
    (
        "model-00001-of-00002.safetensors",
        "https://huggingface.co/google/gemma-4-31B-it/resolve/main/model-00001-of-00002.safetensors",
    ),
    (
        "model-00002-of-00002.safetensors",
        "https://huggingface.co/google/gemma-4-31B-it/resolve/main/model-00002-of-00002.safetensors",
    ),
]


def download_hf_or_curl(repo_id: str, filename: str, dest: Path) -> None:
    """Streams large weights directly to disk via `curl -C -` (<10 MB RAM) with fresh-redirect retries."""
    import os
    import time

    dest.parent.mkdir(parents=True, exist_ok=True)
    url = f"https://huggingface.co/{repo_id}/resolve/main/{filename}"
    token = os.environ.get("HF_TOKEN", "").strip()
    if not token:
        tok_file = Path.home() / ".cache" / "huggingface" / "token"
        if tok_file.exists():
            token = tok_file.read_text(encoding="utf-8").strip()

    # Check remote size via HEAD so we skip completed files and resume partial ones
    head_cmd = ["curl", "-sIL", "--max-time", "15", url]
    cfg = f'header = "Authorization: Bearer {token}"\n' if token else None
    if cfg:
        head_out = subprocess.check_output(head_cmd + ["-K", "-"], input=cfg, text=True)
    else:
        head_out = subprocess.check_output(head_cmd, text=True)
    remote_size = 0
    for line in head_out.splitlines():
        if line.lower().startswith("content-length:"):
            try:
                remote_size = int(line.split(":", 1)[1].strip())
            except ValueError:
                pass
    if remote_size > 0 and dest.exists() and dest.stat().st_size >= remote_size:
        return

    cmd = ["curl", "-L", "--fail", "--http1.1", "-C", "-", "-o", str(dest)]
    for attempt in range(1, 10):
        try:
            if cfg:
                subprocess.run(cmd + ["-K", "-", url], input=cfg, text=True, check=True)
            else:
                subprocess.run(cmd + [url], check=True)
            return
        except subprocess.CalledProcessError as e:
            if remote_size > 0 and dest.exists() and dest.stat().st_size >= remote_size:
                return
            if attempt == 9:
                raise
            print(f"  [retry {attempt}/9] curl exited {e.returncode}, refreshing signed URL...", flush=True)
            time.sleep(2)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--keep", action="store_true", help="Keep downloaded files after benchmarking")
    parser.add_argument("--max-layers", type=int, default=28, help="Layers to sample for throughput/PTQ")
    args = parser.parse_args()

    out_json = REPO_ROOT / ".tmp" / "large_models_bench_report.json"
    results: list[dict] = []
    if out_json.exists():
        results = json.loads(out_json.read_text(encoding="utf-8"))
    done_names = {r["name"] for r in results}

    for name, url in GGUF_TARGETS:
        if name in done_names:
            print(f"=== Skipping {name} (already in {out_json.name}) ===", flush=True)
            continue
        mdir = MODELS_DIR / name
        gguf_path = mdir / f"{name}.gguf"
        # Extract repo_id and filename from https://huggingface.co/<repo_id>/resolve/main/<filename>
        parts = url.split("https://huggingface.co/")[1].split("/resolve/main/")
        repo_id, fname = parts[0], parts[1]
        print(f"=== Downloading {name} (HF_XET_HIGH_PERFORMANCE=1) ===", flush=True)
        download_hf_or_curl(repo_id, fname, gguf_path)

        print(f"=== Benchmarking {name} (Rust/PyO3 AVX2 + PTQ + Base-3) ===", flush=True)
        rep = sna.py_host_gguf_mlgru(str(gguf_path), max_layers=args.max_layers, n_threads=16)
        audit = sna.py_audit_mlgru_ptq_base3_and_sparse(str(gguf_path), max_layers=min(args.max_layers, 14))

        llama_tg16 = None
        if LLAMA_BENCH.exists():
            try:
                out = subprocess.check_output(
                    [str(LLAMA_BENCH), "-m", str(gguf_path), "-t", "16", "-p", "32", "-n", "16", "-r", "1"],
                    text=True,
                    stderr=subprocess.STDOUT,
                )
                llama_tg16 = out.strip()
            except subprocess.CalledProcessError as e:
                llama_tg16 = f"ERR: {e.output[-300:]}"

        entry = {
            "name": name,
            "format": "gguf",
            "architecture": rep["architecture"],
            "hidden_size": rep["hidden_size"],
            "num_hidden_layers": rep["num_hidden_layers"],
            "n_layers_benchmarked": rep["n_layers_benchmarked"],
            "compression_vs_bf16": rep["compression_vs_bf16"],
            "compression_vs_orig": rep["compression_vs_orig"],
            "steady_state_tok_per_s": rep["steady_state_tok_per_s"],
            "mean_sparsity": rep["mean_sparsity"],
            "uniform_1stage_cos_sim": audit["uniform_1stage_cos_sim"],
            "per_row_opt_1stage_cos_sim": audit["per_row_opt_1stage_cos_sim"],
            "residual_2stage_cos_sim": audit["residual_2stage_cos_sim"],
            "base3_compression_vs_bf16": audit["base3_compression_vs_bf16"],
            "avx2_i8_vpmaddubsw_us": audit["avx2_i8_vpmaddubsw_us"],
            "packed_2bit_avx2_us": audit["packed_2bit_avx2_us"],
            "llama_bench": llama_tg16,
        }
        results.append(entry)
        out_json.write_text(json.dumps(results, indent=2), encoding="utf-8")
        print(json.dumps(entry, indent=2), flush=True)
        if not args.keep:
            shutil.rmtree(mdir, ignore_errors=True)

    # 5. Gemma-4-31B safetensors (2 shards = 58.26 GiB)
    if "Gemma-4-31B-safetensors" not in done_names:
        st_dir = MODELS_DIR / "Gemma-4-31B-safetensors"
        print("=== Downloading Gemma-4-31B-safetensors (2 shards, 58.26 GiB) ===", flush=True)
        for fname, _url in GEMMA4_SAFETENSORS:
            download_hf_or_curl("google/gemma-4-31B-it", fname, st_dir / fname)
        print("=== Benchmarking Gemma-4-31B-safetensors ===", flush=True)
        rep_st = sna.py_host_safetensors_mlgru(str(st_dir), max_layers=args.max_layers, n_threads=16)
        entry_st = {
            "name": "Gemma-4-31B-safetensors",
            "format": "safetensors",
            "architecture": rep_st["architecture"],
            "hidden_size": rep_st["hidden_size"],
            "num_hidden_layers": rep_st["num_hidden_layers"],
            "n_layers_benchmarked": rep_st["n_layers_benchmarked"],
            "compression_vs_bf16": rep_st["compression_vs_bf16"],
            "steady_state_tok_per_s": rep_st["steady_state_tok_per_s"],
            "mean_sparsity": rep_st["mean_sparsity"],
            "mean_cosine_sim": rep_st["mean_cosine_sim"],
            "max_abs_err_vs_ref": rep_st["max_abs_err_vs_ref"],
        }
        results.append(entry_st)
        out_json.write_text(json.dumps(results, indent=2), encoding="utf-8")
        print(json.dumps(entry_st, indent=2), flush=True)
        if not args.keep:
            shutil.rmtree(st_dir, ignore_errors=True)

    print(f"Wrote {out_json}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
