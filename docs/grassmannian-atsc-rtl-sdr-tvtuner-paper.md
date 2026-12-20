---
title: "Grassmannian ATSC 1.0/3.0 Decoding with RTL-SDR, wgpu, oxideav, and signals-tvtuner: Mechanics and Computational Complexity"
description: "Formal Lean 4, Rust/PyO3, SymPy, and tauri-web + wgpu + oxideav implementation of Sato Hardy projection, Gr_C(2,4) Plücker Q4 Newton-Cayley projection, McWeeny G-SHP-OSID equalization, Plabic square moves, QCI alias gating, GF(2^m) BCH Frobenius squaring, and 3D bistatic occlusion solving."
---

(grassmannian-atsc-rtl-sdr-tvtuner-paper)=
# Grassmannian ATSC 1.0/3.0 Decoding with RTL-SDR, `wgpu`, `oxideav`, and `signals-tvtuner`: Mechanics and Computational Complexity

```{note}
**Implementation Status (Alpha-Quality Software):** `signals-tvtuner` is **alpha-quality software**. Over-the-air hardware testing to date has been conducted with **only a single-stick RTL-SDR** (`Nooelec NESDR SMart v5`, `0bda:2838`, `3.2 MS/s` max USB rate). The **only end-to-end verified over-the-air decoders so far are Wideband FM (+ RBDS/RDS) and NOAA WX Radio**. Single-stick `3.2 MS/s` ATSC 1.0 (`8-VSB`) achieves RF pilot/spectral lock and passes synthetic/folded-channel unit tests, while live over-the-air ATSC 1.0/3.0 `videoLock` and other international/digital modes (`AM`, `HD Radio`, `DVB-T/T2`, `DAB/DAB+`, `ISDB-T`, `DTMB`) remain unverified on live hardware or require dual-stick coherent / wideband SDR hardware and higher RF SNR.
```

## 1. Introduction & Provenance

Commodity RTL-SDR dongles sample at $2.4\text{--}3.2\text{ MS/s}$, below the $6\text{ MHz}$ ATSC 1.0 (8-VSB) and ATSC 3.0 (COFDM) channel bandwidth. Bridging this gap without an $O(L)$-tap time-domain LMS decision-feedback equalizer ($L \approx 256$) or $O(N^3)$ subspace SVD requires exploiting the projective geometry of the Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(2,4)$ and the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$.

This paper documents the end-to-end mechanics and computational complexity advantages implemented across:
- **Lean 4 Formal Verification:** `Signals.ATSC` (`KleinQuadric`, `McWeenyQCI`, `PlabicEqualizer`, reusing `Signals.SatoGrassmannian.SchubertQFIM`, `Signals.DFT.mcweenyPurificationPoly`, and `Signals.Plabic.gr24HomogeneousVRC`) and `Signals.ATSC3` (`ZadoffChuQCI`, `BCHSyndrome`).
- **Rust & PyO3 Numerical Core:** `src/signals/numerical_adapter/src/atsc/` (`stitch`, `bench`, `fec`, `bch`, `cmaf_demux`, `occlusion_solver`).
- **SymPy & PyO3 Verification:** `sustainablefactory/atsc.py` and `tests/test_atsc_sympy_pyo3.py`.
- **TV Tuner Application Crate:** `src/signals-tvtuner/` (`tauri-web` + `wgpu` + `oxideav`) implementing tuner parameters, ATSC channel scanning/tuning, and PCM volume/mute audio control.
- **Chat Source Provenance:** Derived from `data/chats/Decoding-ATSC-with-RTL-SDR.md` (lines `154–233`, `495–565`, `726–843`, `927–1295`, `2713–3051`, `3763–4214`, `5279–6600`).

---

## 2. Implemented Mechanics

### 2.1 Coherent Dual-Stick Stitching & Sato Hardy Projection ($P_{H+}$)

In `CoherentStitcher` (`atsc/stitch.rs`), two RTL-SDR IQ streams are transformed via radix-2 FFT, aligned in phase offset and fractional delay from their overlap cross-spectrum, fused into an $N_{\mathrm{out}}$-bin spectrum, and multiplied by the Sato Hardy mask `hardyMask` (`Signals.ATSC.SchubertQFIM` / `KleinQuadric`):

$$
H_+(k) = \begin{cases} 1, & k = 0 \text{ or } 2k = N, \\ 2, & 0 < 2k < N, \\ 0, & 2k > N. \end{cases}
$$

This produces the 8-VSB analytic signal directly in the frequency domain without a time-domain Hilbert FIR filter.

### 2.2 $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker $\mathcal{Q}_4$ Newton–Cayley Projection

Reusing `Signals.SatoGrassmannian.SchubertQFIM.Plucker6` (`EuclideanSpace ℂ (Fin 6)`), the Klein quadric residual is

$$
Q_4(p) = p_{12} p_{34} - p_{13} p_{24} + p_{14} p_{23}.
$$

In `projectQ4` (Lean 4 `KleinQuadric.lean`, Rust `atsc/bench.rs`, and WGSL `grassmann_tuner.wgsl`), an empirical bivector $p$ perturbed by AWGN or 2-to-1 spectral aliasing is projected onto $\mathcal{Q}_4$ in $O(1)$ operations along $\nabla Q_4(p)$:

$$
\alpha = \frac{Q_4(p)}{\|p\|_2^2}, \qquad p' = p - \alpha \overline{\nabla Q_4(p)}.
$$

Global carrier phase rotations $e^{i\theta}$ scale all Plücker coordinates by $e^{2i\theta}$, leaving $Q_4(p) = 0$ identically invariant (`kleinQuadric_phase_invariant`).

### 2.3 G-SHP-OSID McWeeny $3P^2 - 2P^3$ Equalizer & Plabic Square Moves

Instead of updating $L = 256$ LMS-DFE taps every symbol, `run_gshp_osid_qci` tracks a rank-$2$ projector $P \in \mathbb{C}^{4\times 4}$ on the Hardy-lifted spinor $(z_+, z_-)$ and restores idempotency every 12 symbols via the single-pass McWeeny polynomial (`Signals.DFT.mcweenyPurificationPoly` and `Signals.ATSC.mcWeeny`):

$$
M(P) = 3 P^2 - 2 P^3.
$$

Near eigenvalues $1$ and $0$, McWeeny contracts errors quadratically:

$$
1 - M(1 - \varepsilon) = \varepsilon^2 (3 - 2\varepsilon), \qquad M(\varepsilon) = \varepsilon^2 (3 - 2\varepsilon).
$$

When a multipath echo crosses a pre/post-echo chart boundary, the Plabic cluster mutation `plabicSquareMove` (`PlabicEqualizer.lean`, bridged to `Signals.Plabic.gr24HomogeneousVRC`) re-charts $(f_1, f_2, f_3, f_4)$ in $O(1)$ while preserving $Q_4 = 0$ identically (`plabicSquareMove_preserves_Q4`, `plabic_vrc_klein_quadric_bridge`).

### 2.4 Segment-Rate QCI Causal Asymmetry & FEC Erasure Doubling

For Hardy-split components $z_+$ ($H^+$) and $z_-$ ($H^-$) over an 832-symbol segment, `qciCausalAsymmetry` computes

$$
A_{\mathrm{QCI}} = \sum_{t} \operatorname{Im}\!\left(z_+(t)\overline{z_-(t - \Delta)} - z_-(t)\overline{z_+(t - \Delta)}\right).
$$

Swapping $H^+$ and $H^-$ negates $A_{\mathrm{QCI}}$ (`qciCausalAsymmetry_swap_neg`). In ATSC 1.0 (`AtscFecPipeline`), symbols failing the QCI reliability gate are flagged as erasures before the 52-branch Ramsey deinterleaver and `Rs207_187` Reed–Solomon decoder, doubling error-correction capacity from $t = 10$ unknown byte errors to $s = 20$ erasures ($2e + s \le 20$). In ATSC 3.0 (`Signals.ATSC3`), `qciGatedLLR` contracts variable-node LLR magnitudes by $w_{\mathrm{QCI}} \in (0, 1]$ without flipping hard-decision signs (`qciGatedLLR_sign_pos`, `qciGatedLLR_abs_le`).

### 2.5 ATSC 3.0 Zadoff–Chu CAZAC & $\mathrm{GF}(2^m)$ BCH Frobenius Squaring

`Signals.ATSC3.ZadoffChuQCI` proves unit modulus (`zadoffChu_normSq_eq_one`) and exact zero-lag autocorrelation $N$ (`zadoffChu_zero_lag_autocorr`) for the ATSC 3.0 bootstrap. `Signals.ATSC3.BCHSyndrome` proves the characteristic-2 Frobenius identity

$$
S_{2j} = S_j^2 \quad \text{over } \mathrm{GF}(2^m),
$$

(`bchSyndrome_even_eq_sq`), justifying evaluating only the $t = 12$ odd syndromes $S_1, S_3, \dots, S_{23}$ in `Atsc3BchDecoder` (`atsc/bch.rs`).

### 2.6 `signals-tvtuner` (`tauri-web` + `wgpu` + `oxideav`) & 3D Bistatic Solver

`src/signals-tvtuner/` exposes the full TV tuner interface over both `axum` HTTP/JSON (`tauri-web`) and optional `tauri` desktop IPC:
- **Params (`TunerParams`):** ATSC 1.0/3.0 mode, RF center frequency, bandwidth, RF gain (`0..49.6` dB), QCI threshold, G-SHP step $\eta$, McWeeny interval, subspace rank, and IQ source.
- **Channels (`ChannelEntry`):** ATSC RF/virtual channel table (`7.1`, `19.1`, `19.2`, `27.1`, `36.1`), channel scan, and instant retuning with FEC field-sync reset.
- **Volume & Media (`VolumeState`, `OxideAvTunerSink`):** `oxideav::RuntimeContext` + `OxideAvMediaSink` CMAF HEVC/AC-4 demuxing (`demux_cmaf_to_oxideav`) with clamped `[0.0, 1.0]` volume and mute gain scaling.
- **GPU Compute (`WgpuPluckerPipeline`):** WGSL compute shader `grassmann_tuner.wgsl` (`project_q4_main`) with deterministic CPU fallback.
- **3D Bistatic Occlusion (`solve_occlusion_3d`):** $6\times 6$ Schubert-QFIM weighted Gauss–Newton solver recovering 3D target position and velocity from bistatic delay-Doppler splats.

### 2.7 Single-Stick Aliased Capture: Implementation & Limitations

For single-dongle operation (`CaptureMode::SingleStickAliased`), one RTL-SDR v3/v4 samples at $3.2\text{ MS/s}$ while the R820T2 analog IF filter is widened to $6\text{ MHz}$ (`R820T2SingleStickConfig` in `atsc/single_stick.rs`, `data/chats/Decoding-ATSC-with-RTL-SDR.md` lines `73–74`, `106`, `444–454`).

**Implementation:**
- **2-Fold Alias Operator (`Signals.ATSC.SingleStickAlias` / `alias_fold_2x`):** Models the $6\text{ MHz} \to 3.2\text{ MS/s}$ Nyquist folding $A: \mathbb{C}^{2N} \to \mathbb{C}^N$, $(AX)_k = X_k + X_{k+N}$, with Lean-verified bilinear adjoint `aliasFold2Adjoint` (`aliasFold2_bilinear_adjoint`).
- **4D Lifting & Unmixing (`lift_single_stick_4d` & `SingleStickAliasedDecoder`):** Decodes raw `.cu8` IQ bytes (`decode_cu8_iq`), computes the frequency-domain Sato $P_{H+}$ Hilbert quadrature $\mathcal{H}\{z\}(t)$, forms the 4D observation vector $[z(t), z^*(t), \mathcal{H}\{z\}(t), z(t-\Delta)]^T$, applies `project_q4` + G-SHP-OSID McWeeny $3P^2 - 2P^3$ unmixing, and flags QCI-gated erasures into `AtscFecPipeline`.
- **`signals-tvtuner` Integration:** `TunerParams::capture_mode = CaptureMode::SingleStickAliased` enforces `r820t2_if_bw_hz >= 6_000_000` and routes `step_frame()` through `SingleStickAliasedDecoder`.

**Limitations:**
1. **$\ge 3\text{ dB}$ Noise-Folding SNR Penalty:** Widening the analog IF filter to $6\text{ MHz}$ while sampling at $3.2\text{ MS/s}$ folds out-of-band thermal noise into $[-1.6, 1.6]\text{ MHz}$, degrading pre-equalization SNR by at least $3\text{ dB}$ even in pure AWGN.
2. **Adjacent-Channel Interference (ACI) Vulnerability:** A $6\text{ MHz}$ analog IF filter admits adjacent-channel energy that can violate the rank-$2$ $\mathrm{Gr}_{\mathbb{C}}(2,4)$ subspace assumption when strong neighboring RF transmitters are present.
3. **Spectral-Inversion Degeneracy at $\Delta f \approx 0$:** When the folded image lands symmetrically on its own conjugate without sufficient Hilbert/multipath asymmetry, second-order covariance cannot separate them; segment-rate QCI causal asymmetry ($S = 832$) is required and degrades under severe flat fading.
4. **Hardware Register & USB 2.0 Constraints:** Widening the R820T2 IF filter requires vendor-specific register overrides (`0x0A`/`0x0B`), and sustained $3.2\text{ MS/s}$ bulk transfers can drop USB 2.0 packets on congested host controllers (requiring fallback to $2.56\text{ MS/s}$ with a higher alias fold ratio).

### 2.8 Hardware-Agnostic `SoapySDR` & Wideband Frontend

To decouple the tuner from RTL2832U/R820T2 hardware (`data/chats/Decoding-ATSC-with-RTL-SDR.md` lines `4481–4652`), `atsc/sdr.rs` defines the unified `IqSource` trait with:
- **`SoapySdrSource` (`--features soapy`):** Opens any SoapySDR device (`driver=hackrf`, `driver=airspy`, `driver=lime`, `driver=plutosdr,uri=...`, `driver=rtlsdr,serial=...`) via `soapysdr = "0.4"`.
- **`FileIqSource`:** Reads offline `.cu8` (RTL-SDR 8-bit), `.cs16` (HackRF/BladeRF/USRP 16-bit), and `.cf32` (GNU Radio 32-bit float) IQ captures.
- **`CaptureMode::Wideband`:** For wideband radios ($\ge 6.144\text{ MS/s}$), `signals-tvtuner` automatically selects the driver's recommended wideband sample rate (e.g., $10\text{ MS/s}$ for Airspy, $8\text{ MS/s}$ for HackRF/LimeSDR/USRP) and bypasses both 2-fold aliasing and 2-stick stitching.

---

## 3. Computational Complexity Advantages

| Pipeline Stage | Conventional Baseline | Grassmannian / Algebraic Implementation | Asymptotic & Practical Advantage |
| --- | --- | --- | --- |
| **Analytic Signal & Stitching** | Time-domain Hilbert FIR: $O(N \cdot K_{\mathrm{FIR}})$ | Frequency-domain Sato $P_{H+}$ mask + radix-2 FFT: $O(N \log N)$ | Eliminates FIR group-delay ripple and $K_{\mathrm{FIR}}$ MACs/sample |
| **$\mathrm{Gr}_{\mathbb{C}}(2,4)$ Manifold Projection** | $4\times 4$ SVD re-orthogonalization: $O(4^3)$ iterative | Closed-form Newton–Cayley $Q_4$ step: $O(1)$ ($18$ complex MACs) | Zero matrix factorizations; branch-free WGSL SIMD execution |
| **Multipath & Alias Equalization** | 256-tap LMS-DFE: $O(L)$ per symbol ($L = 256$) | G-SHP-OSID $4\times 4$ McWeeny: $O(r^2)$ ($r=2$), $1/12$ rate | $>10\times$ fewer MACs/symbol; verified faster in `bench_lms_vs_gshp_osid` |
| **Chart Switching Across Echoes** | Full covariance matrix reset / re-inversion | Plabic square move `plabicSquareMove`: $O(1)$ | Exact $Q_4 = 0$ preservation with 4 scalar ops |
| **RS(207, 187) Error Recovery** | Hard-decision Berlekamp–Massey: $t \le 10$ errors | QCI erasure-gated RS: $2e + s \le 20$ | $2\times$ burst/alias tolerance at $O(S)$ segment cost |
| **ATSC 3.0 BCH Syndromes** | Evaluate all $2t = 24$ syndromes | Frobenius squaring $S_{2j} = S_j^2$: $t = 12$ odd syndromes | $2\times$ reduction in syndrome Horner evaluations |
| **3D Bistatic Occlusion** | Volumetric grid search: $O(N_x N_y N_z N_v)$ | $6\times 6$ Schubert-QFIM Gauss–Newton: $O(K \cdot 36)$ ($K \le 25$) | Sub-millisecond convergence to $< 1\text{ m}$ / $< 0.2\text{ m/s}$ |

---

## 4. Verification Summary

- **Lean 4:** `cd src/signals && lake build Signals SignalsTests` (`3888` jobs, `0` errors).
- **Rust (`signals-numerical-adapter`):** `cargo test atsc` (`23 passed; 0 failed`).
- **Rust (`signals-tvtuner`):** `cargo test` (`3 passed; 0 failed`).
- **Python + SymPy + PyO3:** `pytest -q tests/test_atsc_sympy_pyo3.py` (`10 passed`).
