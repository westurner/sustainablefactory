"""
x86-64 Pretrained Model Hosting for `QCI-NCM-MLGRU` (`PackedTernaryMatrix` + `AVX2`):
  - Pure-Python + NumPy `safetensors` parser (`BF16`, `F16`, `F32`) with zero PyTorch dependency.
  - Converts HuggingFace Transformer checkpoints (e.g. `HuggingFaceTB/SmolLM2-135M` or
    `Qwen/Qwen2.5-0.5B`) into 2-bit packed ternary BitLinear weights (`s_w = 1 / mean|W|`)
    and benchmarks real `x86-64 AVX2` zero-FP-MAC MatVec execution (`py_mlgru_packed_matvec_f32`).
"""

from __future__ import annotations

import json
import struct
import time
import urllib.request
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np
import signals_numerical_adapter as sna


def read_safetensors_header(path: Path) -> tuple[int, dict[str, Any]]:
    """Reads the 8-byte little-endian header size and JSON tensor metadata from `.safetensors`."""
    with path.open("rb") as f:
        header_len = struct.unpack("<Q", f.read(8))[0]
        header = json.loads(f.read(header_len).decode("utf-8"))
    return 8 + header_len, header


def load_safetensors_tensor_f32(
    path: Path, data_offset: int, meta: dict[str, Any]
) -> np.ndarray:
    """Loads a single tensor from `.safetensors` as `float32` (supports `BF16`, `F16`, `F32`)."""
    dtype = meta["dtype"]
    shape = tuple(meta["shape"])
    start, end = meta["data_offsets"]
    with path.open("rb") as f:
        f.seek(data_offset + start)
        raw = f.read(end - start)
    if dtype == "F32":
        return np.frombuffer(raw, dtype="<f4").reshape(shape).copy()
    if dtype == "F16":
        return np.frombuffer(raw, dtype="<f2").astype(np.float32).reshape(shape)
    if dtype == "BF16":
        u16 = np.frombuffer(raw, dtype="<u2").astype(np.uint32)
        return (u16 << 16).view(np.float32).reshape(shape)
    raise ValueError(f"Unsupported safetensors dtype: {dtype}")


def write_minimal_safetensors(path: Path, tensors: dict[str, np.ndarray]) -> None:
    """Writes a dict of `float32` NumPy arrays to `.safetensors` (for unit tests / caching)."""
    header: dict[str, Any] = {}
    chunks: list[bytes] = []
    offset = 0
    for name, arr in tensors.items():
        a32 = np.ascontiguousarray(arr, dtype="<f4")
        raw = a32.tobytes()
        header[name] = {
            "dtype": "F32",
            "shape": list(a32.shape),
            "data_offsets": [offset, offset + len(raw)],
        }
        chunks.append(raw)
        offset += len(raw)
    header_bytes = json.dumps(header, separators=(",", ":")).encode("utf-8")
    with path.open("wb") as f:
        f.write(struct.pack("<Q", len(header_bytes)))
        f.write(header_bytes)
        for c in chunks:
            f.write(c)


def download_hf_model_files(
    repo_id: str, dest_dir: Path, timeout_s: int = 120
) -> tuple[Path, Path]:
    """Downloads `config.json` and `model.safetensors` from HuggingFace Hub if not cached."""
    dest_dir.mkdir(parents=True, exist_ok=True)
    cfg_path = dest_dir / "config.json"
    st_path = dest_dir / "model.safetensors"
    base_url = f"https://huggingface.co/{repo_id}/resolve/main"
    for fname, out_path in (("config.json", cfg_path), ("model.safetensors", st_path)):
        if not out_path.exists() or out_path.stat().st_size == 0:
            req = urllib.request.Request(
                f"{base_url}/{fname}", headers={"User-Agent": "sustainablefactory-mlgru/1.0"}
            )
            with urllib.request.urlopen(req, timeout=timeout_s) as resp, out_path.open("wb") as f:
                while True:
                    buf = resp.read(1 << 20)
                    if not buf:
                        break
                    f.write(buf)
    return cfg_path, st_path


@dataclass
class HostedTernaryLayerStats:
    name: str
    rows: int
    cols: int
    scale: float
    sparsity: float
    cosine_sim: float
    bf16_bytes: int
    packed_2bit_bytes: int
    avx2_matvec_us: float
    max_abs_err_vs_ref: float


def host_safetensors_on_x86_mlgru(
    model_dir: Path,
    max_layers: int | None = None,
    seed: int = 42,
) -> dict[str, Any]:
    """
    Loads a HuggingFace `.safetensors` checkpoint (`config.json` + `model.safetensors`),
    quantizes 2D linear projection matrices (`q/k/v/o/gate/up/down_proj`) into 2-bit packed
    ternary BitLinear weights (`s_w = 1 / mean|W|`), and benchmarks `x86-64 AVX2` zero-FP-MAC
    MatVec execution (`py_mlgru_packed_matvec_f32`).
    """
    cfg = json.loads((model_dir / "config.json").read_text(encoding="utf-8"))
    st_path = model_dir / "model.safetensors"
    data_offset, header = read_safetensors_header(st_path)

    proj_suffixes = (
        "q_proj.weight",
        "k_proj.weight",
        "v_proj.weight",
        "o_proj.weight",
        "gate_proj.weight",
        "up_proj.weight",
        "down_proj.weight",
    )
    layer_names = [k for k in header if k != "__metadata__" and k.endswith(proj_suffixes)]
    if max_layers is not None:
        layer_names = layer_names[:max_layers]

    rng = np.random.default_rng(seed)
    x_cache: dict[int, list[float]] = {}
    stats: list[HostedTernaryLayerStats] = []

    for name in layer_names:
        meta = header[name]
        w_f32 = load_safetensors_tensor_f32(st_path, data_offset, meta)
        rows, cols = w_f32.shape
        mean_abs = float(np.mean(np.abs(w_f32)))
        s_w = 1.0 / max(mean_abs, 1e-12)
        w_q = np.clip(np.round(w_f32 * s_w), -1.0, 1.0).astype(np.int8)
        sparsity = float(np.mean(w_q == 0))
        w_deq = w_q.astype(np.float32) / np.float32(s_w)
        denom = float(np.linalg.norm(w_f32) * np.linalg.norm(w_deq))
        cos_sim = float(np.sum(w_f32 * w_deq) / max(denom, 1e-12))

        if cols not in x_cache:
            x_cache[cols] = rng.standard_normal(cols).astype(np.float32).tolist()
        x_list = x_cache[cols]
        w_i8_list = w_q.ravel().tolist()

        t0 = time.perf_counter()
        y_avx2 = sna.py_mlgru_packed_matvec_f32(w_i8_list, rows, cols, 1.0 / s_w, x_list)
        avx2_us = (time.perf_counter() - t0) * 1e6

        y_ref = w_deq @ np.asarray(x_list, dtype=np.float32)
        max_err = float(np.max(np.abs(np.asarray(y_avx2, dtype=np.float32) - y_ref)))

        stats.append(
            HostedTernaryLayerStats(
                name=name,
                rows=rows,
                cols=cols,
                scale=s_w,
                sparsity=sparsity,
                cosine_sim=cos_sim,
                bf16_bytes=rows * cols * 2,
                packed_2bit_bytes=rows * ((cols + 15) // 16) * 4,
                avx2_matvec_us=avx2_us,
                max_abs_err_vs_ref=max_err,
            )
        )

    total_bf16 = sum(s.bf16_bytes for s in stats)
    total_2bit = sum(s.packed_2bit_bytes for s in stats)
    return {
        "model_type": cfg.get("model_type", "unknown"),
        "hidden_size": cfg.get("hidden_size", 0),
        "num_hidden_layers": cfg.get("num_hidden_layers", 0),
        "n_layers_benchmarked": len(stats),
        "mean_sparsity": float(np.mean([s.sparsity for s in stats])) if stats else 0.0,
        "mean_cosine_sim": float(np.mean([s.cosine_sim for s in stats])) if stats else 0.0,
        "total_bf16_bytes": total_bf16,
        "total_packed_2bit_bytes": total_2bit,
        "compression_ratio": total_bf16 / max(total_2bit, 1),
        "total_avx2_us": sum(s.avx2_matvec_us for s in stats),
        "max_abs_err_vs_ref": max((s.max_abs_err_vs_ref for s in stats), default=0.0),
        "layers": stats,
    }
