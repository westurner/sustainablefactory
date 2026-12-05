---
jupytext:
  text_representation:
    extension: .md
    format_name: myst
---

(grassmannian-cudaq-qec-algorithms-porting-plan-paper)=
# Porting Grassmannian, Plabic VRC, and QCI-GXC Quantum Circuit & Chemistry Simulators to NVIDIA CUDA-Q (`cudaq-qec` and `cudaq-algorithms`)

**Authors:** Wesley Turner, with machine-checked Lean 4, Rust/PyO3, and Python formalization support  
**Date:** December 2026  
**Status:** Architectural Porting Plan & Engineering Blueprint (with live Tequila + CUDA-Q benchmark integration)  
**Companion Papers:**
- [A Rust/PyO3 (`maturin`) Quantum Simulation Backend for `Tequila`: Complex Grassmannians $\mathrm{Gr}_{\mathbb{C}}(k, n)$, Layer-Coded Plabic Vector-Relation Configurations (`VRC`), Madelung/DDF Hydrodynamics, and Quantum Causal Inference (`QCI`) in Lean 4, Rust, and Python](grassmannian-tequila-rust-pyo3-quantum-simulator-paper.md)
- [Layer-Coded Plabic Graphs, Complex Vector-Relation Configurations (`VRC`), and Unrestricted Grassmannian Quantum Chemistry (`QCI-GXC`) in `MADNESS` and `Tequila`](grassmannian-madness-tequila-quantum-chemistry-plabic-vrc-paper.md)
- [Kohn–Sham DFT and Complex Plabic Vector-Relation Configurations (`VRC`)](grassmannian-kohn-sham-dft-complex-plabic-vrc-paper.md)

---

## Abstract

We present a concrete, phased engineering plan for porting our recent advances in machine-checked quantum error correction, complex Grassmannian quantum chemistry, and high-$n$ sparse Plücker circuit simulation—spanning Lean 4 (`Signals.Plabic`, `Signals.DFT`, `QECLean`), Python (`sustainablefactory/qci_grassmannian_dft.py`), and Rust/PyO3 (`src/signals/numerical_adapter/src/tequila_simulator.rs`)—into our forks of NVIDIA's CUDA-Q ecosystem: **`src/cudaq-qec`** (fork of `NVIDIA/cudaq-qec`) and **`src/cudaq-algorithms`** (fork of `NVIDIA/cudaq-algorithms`).

We trace the exact four-stage technical lineage of our stack:
1. **Stage 1 — `Signals.Plabic` (`Plabic.lean`) & `QECLean` Layer Coding:** Finite bicolored rotation systems, decorated boundary permutations, and stabilizer layer-code constructions.
2. **Stage 2 — Complex Grassmannian Vector-Relation Configurations (`VRC`):** Resolving the $x_X = -1$ resonance pole and $x_X = 0$ chart-boundary singularity of rational plabic face weights via homogeneous linear relations $V K^\top = 0$ over $\mathbb{C}[\mathrm{Gr}(k, n)]$.
3. **Stage 3 — `qci_grassmannian_dft.py` (`QCI-GXC`):** Unrestricted spin-polarized Grassmannian manifolds $\mathrm{Gr}_{\mathbb{C}}(N_\alpha, N_{\mathrm{basis}}) \times \mathrm{Gr}_{\mathbb{C}}(N_\beta, N_{\mathrm{basis}})$, Riemannian Cayley-retraction BFGS, McWeeny cubic idempotency distillation ($3\rho^2 - 2\rho^3$), Berry curvature / Chern diagnostics, and topological plabic braiding.
4. **Stage 4 — `tequila_simulator.rs` (`signals` / `grassmann` backend):** Native Rust/PyO3 (`maturin`) hybrid 128-bit sparse-Plücker (`u128` up to $n = 126$ qubits) and multi-threaded Rayon dense $2^n$ butterfly simulator with native multi-qubit `ExpPauli`, Cauchy–Binet `HCB-SPA` chemistry evolution, quantum trajectories (`MCWF`), QFIM/Fubini–Study `QNG`, and Pearl $\operatorname{do}(q=b)$ / Quantum Jeffrey kinematics.

Finally, we specify a GPU-optional `.devcontainer/devcontainer.json` pattern that preserves full NVIDIA GPU acceleration on local workstations while remaining 100% compatible with CPU-only GitHub Codespaces, and we integrate `cudaq` as an optional backend in Tequila's automated benchmark suite (`make test-tequila-cudaq`).

---

## 1. Technical Lineage & Source-to-Target Architecture Map

Our simulation and verification stack evolved through four tightly coupled layers. Each layer maps cleanly onto either **`src/cudaq-qec`** (error correction codes, parity-check matrices, and GPU/CPU decoders) or **`src/cudaq-algorithms`** (quantum chemistry Hamiltonians, orbital-rotation / double-factorization primitives, variational optimizers, and state preparation):

| Lineage Stage | Authoritative Source in `sustainablefactory` | Core Mathematical & Systems Contribution | Primary CUDA-Q Target Fork | Target Submodule / Plugin Surface |
| :--- | :--- | :--- | :--- | :--- |
| **1. Layer Coding & Plabic Routing** | `src/signals/Signals/Plabic.lean`, `src/QECLean/` | Bicolored rotation systems, `DecoratedPermutation`, layer-coded stabilizer parity-check matrices $H_X, H_Z$ | **`src/cudaq-qec`** | `libs/qec/include/cudaq/qec/code.h`, `sparse_binary_matrix.h`, `python/cudaq_qec/plugins/codes/` |
| **2. Complex Grassmannian `VRC`** | `src/signals/Signals/Plabic.lean`, `src/signals/Signals/DFT.lean` | Homogeneous `ComplexPlabicVRC` ($V K^\top = 0$), pole-free square-move cluster mutations at $x_X = -1$ | **`src/cudaq-qec`** & **`src/cudaq-algorithms`** | `plugins/decoders/` (complex phase/syndrome residual decoder) & `cudaq_algorithms/basis_change/` |
| **3. `QCI-GXC` & Riemannian DFT** | `sustainablefactory/qci_grassmannian_dft.py` | $\mathrm{Gr}_{\mathbb{C}}(N_\alpha, N) \times \mathrm{Gr}_{\mathbb{C}}(N_\beta, N)$, Cayley-retraction BFGS, McWeeny $3\rho^2 - 2\rho^3$, braiding | **`src/cudaq-algorithms`** | `python/cudaq_algorithms/chemistry.py`, `double_factorization/`, `fermion/`, `stateprep/` |
| **4. Hybrid Rust/PyO3 Simulator** | `src/signals/numerical_adapter/src/tequila_simulator.rs`, `src/tequila/.../simulator_signals.py` | 128-bit sparse Plücker `u128` ($n \le 126$), Rayon dense butterfly, native `ExpPauli`, `MCWF`, QFIM `QNG` | **`src/cudaq-algorithms`** (+ Tequila `cudaq` bridge) | `cudaq.exp_pauli`, `custatevec`, `cudensitymat`, `pauli_lcu.py`, `trotter.py` |

### 1.1 Architectural Complementarity: Sparse Plücker (`signals`) vs. Dense GPU (`cudaq`)

A central engineering insight from our Tequila benchmarks is that **`signals` and `cudaq` are complementary rather than mutually exclusive**:

- **Dense $2^n$ Regime ($n \le 28\text{–}30$):** `cudaq` targeting `nvidia` (`cuStateVec`) accelerates dense $2^n$ statevector contractions on GPU HBM/GDDR6, bounded by GPU VRAM ($16 \cdot 2^n$ bytes in `fp64`: e.g., $8\text{ GiB}$ RTX 4060 caps at $n \le 28$ in `fp64` or $n \le 29$ in `fp32`; an $80\text{ GiB}$ H100 caps at $n \le 32$).
- **Particle-Number-Conserving Sparse Plücker Regime ($n = 14 \dots 126$):** For `HCB-SPA` / `MRA-PNO` chemistry circuits on $\mathrm{Gr}_{\mathbb{C}}(n_{\mathrm{occ}}, n_{\mathrm{orb}})$, any dense $2^n$ simulator—CPU or GPU—hits the exponential memory wall at $n \approx 28\text{–}32$. Our 128-bit sparse Plücker engine (`u128` bitmasks + Gosper's hack) evolves only the active $\binom{n_{\mathrm{orb}}}{n_{\mathrm{occ}}}$ support and reaches **$n = 126$ qubits in $1.82\text{ ms}$**.
- **Hybrid Execution Strategy:** Porting to CUDA-Q should therefore (a) expose our Plabic/VRC codes and decoders as native `cudaq-qec` plugins, (b) expose our `QCI-GXC` / `HCB-SPA` orbital-rotation and active-space compression as `cudaq-algorithms` preprocessing and kernel builders, and (c) dispatch dense/hardware-targeted subcircuits to `cudaq` (`nvidia` / `tensornet` / QPU targets) while keeping ultra-wide sparse Plücker active spaces on `signals` or a custom `cuSparse` / CUDA Plücker kernel.

---

## 2. Porting Plan for `src/cudaq-qec` (Layer-Coded Plabic Graphs & VRC Decoders)

`src/cudaq-qec` (`libs/qec/`) provides a C++20/CUDA plugin architecture for stabilizer codes (`cudaq::qec::code`), sparse binary parity-check matrices (`cudaq::qec::sparse_binary_matrix`), detector error models (`dem_construction.h`), and GPU-accelerated decoders (`cudaq::qec::decoder`, `nv_qldpc`, `custabilizer`).

### Phase QEC-1: Export `Signals.Plabic` & `QECLean` Layer Codes as `cudaq_qec` Code Plugins

1. **Parity-Check Matrix Bridge (`Plabic.lean` $\to$ `sparse_binary_matrix`):**
   - Extract the incidence and boundary-routing matrices from `Signals.Plabic.RotationSystem` and `QECLean`'s `Layer` stabilizer construction into standard CSS parity-check matrices $(H_X, H_Z)$ satisfying the symplectic orthogonality condition:

   $$
   H_X H_Z^\top \equiv 0 \pmod{2}
   $$

   - Serialize verified $(H_X, H_Z)$ instances and logical operators $(L_X, L_Z)$ from Lean 4 / Python into JSON/CSR fixtures consumed by `cudaq::qec::code_matrices`.
2. **Register a `plabic_layer_code` Plugin in `src/cudaq-qec`:**
   - Implement `libs/qec/python/cudaq_qec/plugins/codes/plabic_layer_code.py` (and a C++ counterpart under `libs/qec/lib/codes/`) subclassing `cudaq_qec.Code`.
   - Generate CUDA-Q syndrome extraction kernels (`@cudaq.kernel`) that schedule CNOT/CZ layers according to the cyclic `rotation` order of `Signals.Plabic.RotationSystem`, preserving fault-tolerant hook-error ordering.

### Phase QEC-2: GPU-Accelerated Decoding with `nv_qldpc` & Custom `PlabicVRCDecoder`

1. **Baseline GPU Decoding via `nv_qldpc` (`BP+OSD` / `Relay-BP`):**
   - Feed the `plabic_layer_code` parity-check matrices directly into `cudaq_qec`'s existing `nv-qldpc-decoder` and `custabilizer` DEM sampler (`dem_sampling.py`) to obtain baseline logical error rates $p_L(p)$ on GPU.
2. **Complex Plabic `VRC` Soft-Information & Relation-Residual Decoder:**
   - Implement a custom C++/CUDA decoder plugin `libs/qec/python/cudaq_qec/plugins/decoders/plabic_vrc_decoder.py` (backed by a C++ `cudaq::qec::decoder` subclass) that augments binary syndrome decoding with continuous complex `VRC` relation residuals:

   $$
   R_{\mathrm{VRC}} = V K^\top, \qquad \|R_{\mathrm{VRC}}\|_F^2 = \operatorname{Tr}\!\left((V K^\top)(V K^\top)^\dagger\right)
   $$

   - Use soft-measurement / homodyne likelihoods from `Signals.Homodyne` / `tequila_simulator.rs` to weight edge priors in `BP+OSD`, and apply McWeeny cubic purification ($3\rho^2 - 2\rho^3$) on decoded logical density matrices when benchmarking noisy logical channels.

---

## 3. Porting Plan for `src/cudaq-algorithms` (`QCI-GXC`, `HCB-SPA`, & Sparse Plücker Chemistry)

`src/cudaq-algorithms` (`python/cudaq_algorithms/`) provides modular quantum chemistry and linear-algebra primitives: `chemistry.py` (`spin_orbital_tensors`, `qubit_hamiltonian`, `from_fcidump`, `from_pyscf`), `double_factorization/`, `fermion/` (Jordan–Wigner), `basis_change/`, `pauli_lcu.py`, `trotter.py`, `qsvt.py`, and `stateprep/`.

### Phase ALG-1: Bridge `qci_grassmannian_dft.py` (`QCI-GXC`) to `cudaq_algorithms.chemistry`

1. **Unrestricted Spin-Polarized Grassmannian Preprocessing:**
   - Add `python/cudaq_algorithms/grassmann_gxc.py` wrapping `AdvancedComplexGrassmannianXC` and `RiemannianGrassmannianOptimizer` from `sustainablefactory/qci_grassmannian_dft.py`.
   - Use Riemannian Cayley-retraction BFGS on $\mathrm{Gr}_{\mathbb{C}}(N_\alpha, N_{\mathrm{basis}}) \times \mathrm{Gr}_{\mathbb{C}}(N_\beta, N_{\mathrm{basis}})$ to produce pre-optimized, pole-free (`VRC`-regularized) molecular orbitals before calling `cudaq_algorithms.double_factorization` or `cudaq_algorithms.chemistry.qubit_hamiltonian`.
   - Ensure complex-integral compatibility by passing `validate_symmetry=False` to `spin_orbital_tensors` when complex Plabic / magnetic-field orbitals break real 8-fold chemist symmetry.
2. **Givens / Cauchy–Binet Basis-Change Kernels (`basis_change/`):**
   - Port the Cauchy–Binet orbital-rotation decomposition from `tequila_simulator.rs` (`simulate_plucker_hcb`) into `@cudaq.kernel` Givens-rotation networks in `cudaq_algorithms/basis_change/`, enabling hardware-native orbital rotations on `nvidia` (`cuStateVec`) and QPU targets.

### Phase ALG-2: Port `tequila_simulator.rs` Primitives to CUDA-Q Kernels & `cuQuantum`

1. **Native Multi-Qubit `ExpPauli` & `HCB-SPA` Ansätze:**
   - Map `tequila_simulator.rs`'s native `ExpPauli` gate ($e^{-i\theta P / 2}$) directly to `cudaq.exp_pauli(theta, qubits, pauli_word)` inside `@cudaq.kernel` builders, avoiding CNOT-ladder overhead in Python compilation.
   - Implement an `hcb_spa_ansatz` kernel generator in `cudaq_algorithms/stateprep/` that prepares Hardcore-Boson (`HCB`) pair states on $\mathrm{Gr}_{\mathbb{C}}(n_{\mathrm{occ}}, n_{\mathrm{orb}})$ with `RY` + `CNOT` pair-excitation blocks.
2. **QFIM / Fubini–Study `QNG` & Quantum Trajectories (`cuDensityMat`):**
   - Port the Kähler-regularized Quantum Natural Gradient (`compute_natural_gradient`, respecting $F_{\mu\mu} = 4 g_{\mu\mu}^{\mathrm{FS}}$ so $\Delta\theta_{\mathrm{QNG}}(F) = \frac{1}{4}\Delta\theta_{\mathrm{QNG}}(g^{\mathrm{FS}})$) into a `cudaq.optimizers` driver using `cudaq.observe` parameter-shift batches (parallelizable across GPUs via `cudaq.observe_async`).
   - Map `simulate_quantum_trajectories` (`MCWF` + Kraus + McWeeny $3\rho^2 - 2\rho^3$) to CUDA-Q's `dynamics` / `cudensitymat` backend (`cudaq.evolve`) for GPU-accelerated open-system Lindblad validation.
3. **Optional CUDA Sparse-Plücker Engine (`u128` $\to$ CUDA `__uint128_t` / Thrust):**
   - For particle-number-conserving chemistry beyond the $n \approx 30$ dense GPU VRAM wall, port the `tequila_simulator.rs` 128-bit sparse Plücker hash/sorted-vector kernel to a custom CUDA/C++ extension using `__uint128_t` bitmasks and warp-level butterfly reductions, bridging directly into `cudaq_algorithms` and `tequila`.

---

## 4. GPU-Optional `.devcontainer/devcontainer.json` for Local Workstations & GitHub Codespaces

Currently, `.devcontainer/devcontainer.json` passes hard GPU flags in `runArgs`:

```json
"runArgs": [
  "--userns=keep-id",
  "--security-opt=label=disable",
  "--net=host",
  "--gpus=all",
  "--device", "/dev/dri",
  "-e", "NVIDIA_DRIVER_CAPABILITIES=compute,graphics,utility,video"
]
```

**Why this fails on GitHub Codespaces (and non-GPU hosts):**
- `--gpus=all` causes Docker/Podman container creation to fail immediately on hosts without `nvidia-container-toolkit` or an NVIDIA GPU.
- `--device /dev/dri` fails on headless cloud runners that lack DRI render nodes.
- `--userns=keep-id` and the host Podman socket bind-mount (`${localEnv:XDG_RUNTIME_DIR}/podman/podman.sock`) are specific to local rootless Podman workstations and are unavailable on standard Docker-based GitHub Codespaces.

### Recommended Portable Architecture

1. **Default `.devcontainer/devcontainer.json` (Codespaces + CPU/GPU auto-capable):**
   - Remove `--gpus=all`, `--device /dev/dri`, and `--userns=keep-id` from `runArgs`.
   - Declare `"hostRequirements": { "gpu": "optional" }` (supported by the Dev Containers specification and GitHub Codespaces GPU machine types: allocates a GPU when available, and silently falls back to CPU when not).
   - Keep `NVIDIA_DRIVER_CAPABILITIES=compute,utility` as a harmless environment variable (ignored when no NVIDIA runtime is attached).
   - In Python/CUDA-Q code, auto-select the target at runtime:

   ```python
   import cudaq

   if cudaq.num_available_gpus() > 0:
       cudaq.set_target("nvidia")
   else:
       cudaq.set_target("qpp-cpu")
   ```

2. **Local Workstation GPU Override (`.devcontainer/gpu-podman/devcontainer.json`):**
   - Keep the existing rootless Podman + `--gpus=all` + `--device /dev/dri` + Podman socket bind-mount configuration in `.devcontainer/gpu-podman/devcontainer.json` so VS Code / Dev Containers CLI users on local Linux+NVIDIA+Podman machines can select **"Sustainable Factory (Local GPU + Podman)"** while GitHub Codespaces and CI automatically pick the portable default `.devcontainer/devcontainer.json`.

---

## 5. Verification & Optional Tequila + CUDA-Q Benchmark Integration

To establish a reproducible baseline before porting kernels into `src/cudaq-qec` and `src/cudaq-algorithms`, we integrated `cudaq` as an optional backend in Tequila's benchmark runner:
- `src/tequila/src/tequila/simulators/simulator_signals.py`: Added `"cudaq"` to the auto-detected candidate backend lists across `benchmark_dense_expectation_scaling`, `benchmark_dense_memory_wall_limit`, `benchmark_plucker_hcb_chemistry_scaling`, and `benchmark_vqe_optimization_and_wavefunction` (skipped automatically when `cudaq` is not installed).
- `Makefile`: Added `make test-tequila-cudaq` (`TEQUILA_BACKENDS_CUDAQ ?= signals,qulacs,cudaq`), writing JSON and Markdown reports to `docs/reports/tequila/`.

```bash
# Run the optional CUDA-Q comparative benchmark (requires `pip install cuda-quantum-cu12`)
make test-tequila-cudaq
```

Live benchmark measurements comparing `signals`, `qulacs`, and `cudaq` (`CUDA-Q 0.17.0`, `target: nvidia` / `cuStateVec`) on this workstation (**NVIDIA GeForce RTX 4060 Laptop GPU, 8 GiB VRAM**) are logged in `docs/reports/tequila/tequila_simulator_benchmark__suite:quick__max:4__backends:signals,qulacs,cudaq.{json,md}`:

| Benchmark Regime | Configuration | **`signals` (Rust/PyO3)** | `qulacs` (CPU C++) | `cudaq` (GPU `nvidia`) | Speedup (`signals` vs. `cudaq`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Dense $2^n$ Expectation** | $n=4, M=16$ | **$0.376\text{ ms}$** | $7.063\text{ ms}$ | $10.578\text{ ms}$ | **$28.15\times$** |
| **Dense $2^n$ Expectation** | $n=10, M=40$ | **$1.239\text{ ms}$** | $59.132\text{ ms}$ | $19.167\text{ ms}$ | **$15.47\times$** (`cudaq` beats `qulacs` by $3.1\times$) |
| **Dense $2^n$ Warm Statevec** | $n=14$ | **$1.61\text{ ms}$** | $84.14\text{ ms}$ | $11.13\text{ ms}$ | **$6.91\times$** (`cudaq` beats `qulacs` by $7.6\times$) |
| **`HCB-SPA` Chemistry** | $\mathrm{Gr}_{\mathbb{C}}(4,14)$ | **$0.147\text{ ms}$** | $101.219\text{ ms}$ | $10.293\text{ ms}$ | **$70.17\times$** |
| **`HCB-SPA` Chemistry** | $\mathrm{Gr}_{\mathbb{C}}(6,64)$ | **$1.183\text{ ms}$** | `SKIPPED_DENSE_WALL` | `SKIPPED_DENSE_WALL` | **$\infty$** |
| **`HCB-SPA` Chemistry** | $\mathrm{Gr}_{\mathbb{C}}(8,126)$ | **$4.680\text{ ms}$** | `SKIPPED_DENSE_WALL` | `SKIPPED_DENSE_WALL` | **$\infty$** |
| **Full VQE `tq.minimize`** | $n=4$, BFGS | **$66.327\text{ ms}$** | $1{,}058.623\text{ ms}$ | $2{,}557.809\text{ ms}$ | **$38.56\times$** |

Full details and cross-backend comparisons are also recorded in [Section 4.5 of the Tequila Rust/PyO3 Simulator Paper](grassmannian-tequila-rust-pyo3-quantum-simulator-paper.md).

### 5.1 `signals` (Rust) vs. `cudaq` (GPU `nvidia`) vs. `cudaq-cpp` (C++20/OpenMP + `__uint128_t`) Variant Comparison

To eliminate Python `@cudaq.kernel` list-encoding overhead and bring our 128-bit sparse Plücker engine directly into C++20 for `cudaq-algorithms` and `cudaq-qec`, we implemented [`src/cudaq-algorithms/cpp/grassmann_cudaq_cpp.hpp`](../src/cudaq-algorithms/cpp/grassmann_cudaq_cpp.hpp) (`run_dense_benchmark_cpp`, `run_plucker_hcb_cpp`, `decode_syndrome_weight1_cpp`):

| Regime & Configuration | **`signals` (Rust/PyO3)** | **`cudaq-cpp` (C++20/OpenMP + `__uint128_t`)** | **`cudaq` (Python GPU `nvidia` / `cuStateVec`)** | Winning Variant |
| :--- | :---: | :---: | :---: | :--- |
| **Dense $2^n$ ($n=4$, $L=2, M=16$)** | $0.065\text{ ms}$ | **$0.040\text{ ms}$** | $8.918\text{ ms}$ | `cudaq-cpp` ($220\times$ faster than Python `cudaq`) |
| **Dense $2^n$ ($n=6$, $L=3, M=30\text{–}40$)** | $0.138\text{ ms}$ | **$0.126\text{ ms}$** | $11.688\text{ ms}$ | `cudaq-cpp` ($93\times$ faster than Python `cudaq`) |
| **Dense $2^n$ ($n=14$, $L=4, M=120$)** | **$3.161\text{ ms}$** | $34.401\text{ ms}$ | $18.569\text{ ms}$ | `signals` (Rayon SIMD butterfly) |
| **Dense $2^n$ ($n=24$, $L=4, M=120$)** | $2{,}459.68\text{ ms}$ | $6{,}752.77\text{ ms}$ | **$406.105\text{ ms}$** | `cudaq` GPU `cuStateVec` ($6.06\times$ faster than `signals`) |
| **Dense $2^n$ ($n=28$, $4.00\text{ GiB}$)** | $9{,}443.78\text{ ms}$ | — | **$891.45\text{ ms}$** | `cudaq` GPU `cuStateVec` ($10.59\times$ faster than `signals`) |
| **`HCB-SPA` $\mathrm{Gr}_{\mathbb{C}}(4,14)$** | **$0.044\text{ ms}$** | $0.106\text{ ms}$ | $7.181\text{ ms}$ | `signals` / `cudaq-cpp` ($68\times\text{–}163\times$ faster than GPU) |
| **`HCB-SPA` $\mathrm{Gr}_{\mathbb{C}}(6,64)$** | **$0.342\text{ ms}$** | **$0.347\text{ ms}$** | OOM ($256\text{ EiB}$) | `signals` & `cudaq-cpp` (tie at $\sim 0.34\text{ ms}$) |
| **`HCB-SPA` $\mathrm{Gr}_{\mathbb{C}}(8,126)$** | $1.819\text{ ms}$ | **$1.434\text{ ms}$** | OOM ($8.5\times 10^{37}$) | `cudaq-cpp` (`__uint128_t`, $1.27\times$ faster than Rust) |

### 5.2 Before-and-After Test Coverage Verification (100% Python & C++ Branch Coverage)

Every Python and C++ module introduced by this porting plan was verified with `coverage run --branch` (`tests/test_cudaq_porting_plan.py`) and `g++ -std=c++20 -O0 --coverage` + `gcov -b` (`src/cudaq-algorithms/cpp/test_grassmann_cudaq_cpp.cpp`):

| Module | Language | Before (Line / Branch) | After (Line / Branch) | Tool & Test Suite |
| :--- | :---: | :---: | :---: | :--- |
| `src/cudaq-algorithms/python/cudaq_algorithms/grassmann_gxc.py` | Python | `100%` (48/48, 2/2 br) | **`100%` (48/48, 2/2 br)** | `coverage run --branch` |
| `src/cudaq-algorithms/python/cudaq_algorithms/stateprep/hcb_spa.py` | Python | `59%` (22/33, 6/8 br) | **`100%` (23/23, 4/4 br)** | `coverage run --branch` |
| `src/cudaq-qec/libs/qec/python/cudaq_qec/plugins/codes/plabic_layer_code.py` | Python | `54%` (65/103, 20/22 br) | **`100%` (82/82, 6/6 br)** | `coverage run --branch` |
| `src/cudaq-qec/libs/qec/python/cudaq_qec/plugins/decoders/plabic_vrc_decoder.py` | Python | `66%` (53/70, 23/30 br) | **`100%` (70/70, 30/30 br)** | `coverage run --branch` |
| **Python Subtotal (4 new modules)** | Python | `66%` (188/254, 51/62 br) | **`100%` (223/223, 42/42 br)** | `pytest -q tests/test_cudaq_porting_plan.py` |
| `src/cudaq-algorithms/cpp/grassmann_cudaq_cpp.hpp` | C++20 | N/A (new) | **`100.00%` lines (125/125), `100.00%` branches executed (106/106)** | `g++ --coverage` + `gcov -b` |

---

## 6. Phased Implementation Checklist

| Phase | Target Repo / File | Deliverable | Validation Gate |
| :--- | :--- | :--- | :--- |
| **0. Baseline & DevContainer** | `Makefile`, `src/tequila/.../simulator_signals.py`, `.devcontainer/` | Optional `cudaq` Tequila benchmark + Codespaces-safe `devcontainer.json` | `make test-tequila-cudaq` logs JSON/MD; `cudaq` target auto-fallback works on CPU & GPU |
| **1. `cudaq-qec` Layer Code** | `src/cudaq-qec/libs/qec/python/cudaq_qec/plugins/codes/plabic_layer_code.py` | `Plabic.lean` / `QECLean` CSS $(H_X, H_Z)$ plugin + `@cudaq.kernel` syndrome circuit | `H_X @ H_Z.T % 2 == 0` verified; DEM sampling via `custabilizer` |
| **2. `cudaq-qec` VRC Decoder** | `src/cudaq-qec/libs/qec/python/cudaq_qec/plugins/decoders/plabic_vrc_decoder.py` | `nv_qldpc` baseline + soft-information `V K^T` residual & McWeeny decoder | Logical error rate benchmark vs. standard `BP+OSD` |
| **3. `cudaq-algorithms` QCI-GXC** | `src/cudaq-algorithms/python/cudaq_algorithms/grassmann_gxc.py` | Riemannian Cayley BFGS orbital pre-optimizer $\to$ `double_factorization` / `chemistry.py` | Exact energy match vs. `qci_grassmannian_dft.py` on $\mathrm{H}_2$, $\mathrm{LiH}$, $\mathrm{H}_2\mathrm{O}$ |
| **4. `cudaq-algorithms` Kernels** | `src/cudaq-algorithms/python/cudaq_algorithms/stateprep/hcb_spa.py` | Native `cudaq.exp_pauli` `HCB-SPA` ansatz, Givens rotations, QFIM `QNG` | Agreement to $< 10^{-12}$ with `signals` backend; GPU vs. CPU scaling report |
