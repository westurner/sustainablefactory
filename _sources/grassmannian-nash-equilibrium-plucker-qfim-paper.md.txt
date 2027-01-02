# Grassmannian Nash Equilibria, Zampetakis (`2612.06298v1`) Algebraic Verification, and Certified Hybrid Solvers in Lean 4, Rust/`PyO3`, and Python/`SymPy`

**Authors:** Wesley Turner, with AI-assisted formalization and numerical auditing  
**Date:** December 26, 2026  
**Source Provenance:** `data/chats/Grassmannian-Nash-Equilibrium.md`  
**Formal & Executable Artifacts:**
- Lean 4: [`src/signals/Signals/NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean) & [`src/signals/SignalsTests.lean`](../src/signals/SignalsTests.lean)
- Rust/`PyO3`: [`src/signals/numerical_adapter/src/grassmannian_nash.rs`](../src/signals/numerical_adapter/src/grassmannian_nash.rs) (with standard baseline in [`nash_equilibrium.rs`](../src/signals/numerical_adapter/src/nash_equilibrium.rs)) & [`src/signals/numerical_adapter/src/lib.rs`](../src/signals/numerical_adapter/src/lib.rs)
- Python/`SymPy`: [`sustainablefactory/nash_equilibrium.py`](../sustainablefactory/nash_equilibrium.py)
- Parameterized Tests: [`tests/test_nash_equilibrium_sympy_pyo3.py`](../tests/test_nash_equilibrium_sympy_pyo3.py)
- Sequel / Applied Extension: [Grassmannian Plücker-Minor Options Pricing, `G-DDF-TEM`, Dual-Schubert QFIM QHO Fitting, and Quantum Causal Inference](grassmannian-options-pricing-qho-qci-paper.md)
- Phase Diagram & Continua: [Branchless Grassmannian Nash Phase Diagrams, Degenerate Boundary Continua, and General-Purpose Slavnov–Gram DPP Repulsion](grassmannian-phase-diagram-slavnov-dpp-paper.md)
- Pareto & Bargaining: [Pareto Optimality Frontiers, Nash–Pareto Gaps, Nash Bargaining, Quantum Pareto Escape, and Cross-Language Module Architecture](grassmannian-pareto-frontier-nash-bargaining-paper.md)
- Minimax & Yao's Principle: [Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Programs](grassmannian-quantum-minimax-yao-dual-lp-paper.md)

---

## Abstract

We formalize and cross-verify a projective, Grassmannian framework for bimatrix Nash equilibria spanning **Lean 4** (zero `sorry`), **Rust/`PyO3`** (with `rstest` parameterized tests), and **Python/`SymPy`** (with `pytest.mark.parametrize` validation). First, we prove that for any $k \times (k+1)$ augmented payoff matrix $\tilde{M} = [M \mid -\mathbf{1}]$ over a commutative ring $R$, the alternating signed maximal minors (Plücker coordinates) annihilate $\tilde{M}$ identically (`mulVec_pluckerKernelVec_eq_zero`), and strict same-sign positivity on the first $k$ coordinates normalizes uniquely into the open probability simplex (`plucker_probs_sum_one`). We establish the Segre/Klein quadric embedding for $2 \times 2$ games (`segre_plucker_quadric`), the unique intersection of Matching Pennies at $(1/4, 1/4, 1/4, 1/4)$, and the equivalence of division-free integer best-response sign checks with rational inequalities (`division_free_br_iff`). Second, we formally verify the five core algebraic and combinatorial identities of Zampetakis's End-of-Line factoring reduction (`2612.06298v1`, `lem:conic-chart`, `lem:N-sources`, `lem:involution`, `prop:one-source`, `eq:charge`, and `lem:biquadratic`) while documenting the red-team complexity boundary. Third, we implement and validate a Rust/`PyO3` numerical suite covering Strong Mpemba–QFIM warm-starting on generalized Rock–Paper–Scissors ($n \in \{3, 5, 7, 15, 25\}$), a division-free $2 \times 2$ spinor phase-diagram sweep with exact zero Segre residual, multi-equilibrium `G-EBR` + Slavnov–Gram DPP optimization with `QCI` $\operatorname{do}()$-regret auditing, Bass–Ihara non-backtracking cycle diagnostics separating 1-cocycle holonomy ($+1$) from Schwinger 2-cocycle products ($-1$), `QCI-GXC` predictor–corrector homotopy continuation with automatic Plabic square-move pivoting, Complex Plabic `VRC` regularization of singular strata, and a bit-exact division-free Grover oracle simulator. Throughout, we maintain a strict epistemic boundary: **none of these results establishes a polynomial-time worst-case algorithm for $\mathsf{PPAD}$-complete Nash equilibria or integer factoring, nor an unconditional quantum speedup without full state-preparation and oracle gate accounting.**

---

## Check Figures & Evidence Boundary Summary

| Component | Verified Check Figure | Lean 4 Status | Rust/`PyO3` Status | Python/`SymPy` Status | Source Citation |
| --- | --- | --- | --- | --- | --- |
| Battle of the Sexes mixed NE | $x=(2/3,1/3)$, $y=(1/3,2/3)$, $u=v=2/3$ | `certified_check_figures` | `max_dev_regret <= 1e-12` | Exact `Rational(2, 3)` | `Grassmannian-Nash-Equilibrium.md:4034-4042` |
| Matching Pennies Klein quadric | $p_{ij} = 1/4$, $\|p_{00}p_{11}-p_{01}p_{10}\|=0$ | `matching_pennies_unique_intersection` | `segre_residual < 1e-15` | Exact `Rational(1, 4)` | `Grassmannian-Nash-Equilibrium.md:123-173` |
| Rock–Paper–Scissors ($3\times 3$) | $x=y=(1/3,1/3,1/3)$, $u=v=0$ | `certified_check_figures` | `max_err < 1e-14` | Exact `Rational(1, 3)` | `Grassmannian-Nash-Equilibrium.md:4045-4046` |
| Generalized RPS ($n=15,25$) | `nodes_checked = 1`, err $< 10^{-13}$ | — (numerical) | `rstest` pass ($n \le 25$) | `pytest` pass ($n \le 25$) | `Grassmannian-Nash-Equilibrium.md:1801-1822` |
| Zampetakis $N=15$ counts | $L=3360$, $H=3390$, $2(\|\mathcal{D}\|-\|\mathcal{E}\|)=30$ | `signed_excess_two_mul` | `matches_2n = true` | Exact for $N \in \{3,5,7,9,15,21,35\}$ | `Grassmannian-Nash-Equilibrium.md:727-863` |
| Zampetakis `eq:charge` | $1+s_1+s_2+s_3 = kN$, $k \in \{-1,0,1\}$ | `projective_charge_identity` | — (exact integer) | Exhaustive $N \in \{3,5,7,9,15\}$ | `Grassmannian-Nash-Equilibrium.md:1066-1158` |
| $2\times 2$ phase diagram sweep | Max Segre residual $= 0.00$ | `segre_plucker_quadric` | $128\times 128$ exact `0.0` | `pytest` pass | `Grassmannian-Nash-Equilibrium.md:2852-2870` |
| $K_4 \setminus \{e\}$ Bass–Ihara ($u=0.25$) | $\text{LHS}=\text{RHS}=0.93091965$, $\rho(B)\approx 1.52138$ | — (finite matrix) | `bass_abs_diff < 1e-12` | `pytest` pass | `Grassmannian-Nash-Equilibrium.md:4290`, `4708-4716` |
| Cocycle holonomy separation | 1-cocycle $= +1$, 2-cocycle $= -1$ | `holonomy_separation_3cycle` | `holonomy_1=1, product_2=-1` | `pytest` pass | `Grassmannian-Nash-Equilibrium.md:4290`, `4708-4716` |
| `QCI-GXC` residual identity | $(A+\varepsilon\Delta A)(w+\varepsilon\Delta w)-\mathbf{1}=\varepsilon^2\Delta A\Delta w$ | `gxc_first_order_shift_residual` | $O(\varepsilon^2)$ check | Exact symbolic + $\varepsilon \in \{10^{-2},10^{-3},10^{-4}\}$ | `Grassmannian-Nash-Equilibrium.md:5022-5035` |
| $4\times 4$ homotopy phase transition | `pivots >= 1`, `drift < 1e-10` | — (numerical) | Both valid NE branches verified | `steps in {200, 1000}` pass | `Grassmannian-Nash-Equilibrium.md:5679-5692` |
| Complex Plabic `VRC` ($A_{\text{deg}}$) | real shadow $[0.5, 0.5]$, imag $< 10^{-10}$ | — (numerical) | `max_imag_leakage < 1e-10` | `pytest` pass | `Grassmannian-Nash-Equilibrium.md:5022-5033` |
| Reversible Grover oracle qubits | BoS: $75$ qubits ($3$ marked); RPS: $84$ qubits ($\|111\rangle\|111\rangle=63$) | — (resource est.) | `75`, `84` match | Bit-exact sim ($p \ge 0.94, 0.99$) | `Grassmannian-Nash-Equilibrium.md:3648-3698` |

---

## 1. Projective Geometry of Bimatrix Nash Equilibria

### 1.1 The Segre Embedding and the Klein Quadric ($2 \times 2$)

For a two-player $2 \times 2$ game with mixed strategies $x = (x_0, x_1) \in \mathbb{P}^1$ and $y = (y_0, y_1) \in \mathbb{P}^1$ restricted to $\Delta_1 \times \Delta_1$, the Segre map embeds independent joint strategy profiles into $\mathbb{P}^3$ (`data/chats/Grassmannian-Nash-Equilibrium.md:64-78`):

$$
\sigma: \mathbb{P}^1 \times \mathbb{P}^1 \hookrightarrow \mathbb{P}^3, \qquad (x, y) \mapsto [p_{00} : p_{01} : p_{10} : p_{11}] = [x_0 y_0 : x_0 y_1 : x_1 y_0 : x_1 y_1].
$$

Its image is cut out by the Klein quadric relation:

$$
\mathcal{Q}: \quad p_{00} p_{11} - p_{01} p_{10} = 0.
$$

In Lean 4 (`segre_plucker_quadric`), this vanishes identically over every commutative ring $R$. For **Matching Pennies**, where $A = \begin{pmatrix} 1 & -1 \\ -1 & 1 \end{pmatrix}$ and $B = -A$, Player 1 and Player 2 indifference lift to linear hyperplanes $H_1$ and $H_2$ in $\mathbb{P}^3$ (`data/chats/Grassmannian-Nash-Equilibrium.md:123-173`). Intersecting $\mathcal{Q} \cap H_1 \cap H_2$ with the simplex normalization $\sum_{i,j} p_{ij} = 1$ yields the unique point $p^* = (1/4, 1/4, 1/4, 1/4)$, formalized in Lean 4 as `matching_pennies_unique_intersection`.

### 1.2 Plücker Coordinates for General $m \times n$ Supports

For an $m \times n$ bimatrix game $(A, B)$ and equal-size supports $S_1, S_2$ of cardinality $k$, the augmented matrix $\tilde{A}_{S_1, S_2} = [A_{S_1, S_2} \mid -\mathbf{1}] \in R^{k \times (k+1)}$ defines a kernel subspace in $\mathrm{Gr}(1, k+1)$ (`data/chats/Grassmannian-Nash-Equilibrium.md:79-100`, `174-200`). Its alternating signed maximal minors are:

$$
v_j = (-1)^j \det(\tilde{M}_{\setminus j}), \qquad j \in \{0, \dots, k\}.
$$

In [`src/signals/Signals/NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean), `mulVec_pluckerKernelVec_eq_zero` proves $\tilde{M} v = 0$ over any commutative ring $R$ by Laplace expansion of the $(k+1) \times (k+1)$ matrix obtained by prepending row $i$ to $\tilde{M}$. When all $k$ strategy minors share the same strict sign (`StrictlyPositiveOnSupport`), `plucker_probs_sum_one` proves their sum $s$ is nonzero, every normalized ratio $w_j / s$ is strictly positive, and $\sum_j w_j / s = 1$.

Moreover, for exact integer arithmetic (used in the reversible Grover oracle), `division_free_br_iff` proves that when $\sigma_y s_y > 0$ with $\sigma_y \in \{+1, -1\}$, the rational best-response inequality $r / s_y \le u_{\text{num}} / s_y$ is strictly equivalent to the division-free integer sign check:

$$
\sigma_y (u_{\text{num}} - r) \ge 0.
$$

---

## 2. Zampetakis (`2612.06298v1`) Factoring Reduction: Verified Algebra & Red-Team Audit

The preprint [Zampetakis (2026), `2612.06298v1`](ref-zampetakis2026) reduces integer factorization to finding a Nash equilibrium via an End-of-Line ($\mathrm{EOL}$) graph over $\mathbb{Z}/N\mathbb{Z}$ (`data/chats/Grassmannian-Nash-Equilibrium.md:682-726`). Because finding a general bimatrix Nash equilibrium is $\mathsf{PPAD}$-complete ([Daskalakis–Goldberg–Papadimitriou 2006](ref-dgp2006); [Chen–Deng–Teng 2009](ref-cdt2009)), such a reduction places factoring inside $\mathsf{PPAD}$ only if game size, payoff bit-length, and approximation tolerance all scale as $\operatorname{poly}(\log N)$.

### 2.1 Formally Verified Core Identities (Zero `sorry`)

Five algebraic and combinatorial lemmas underlying Sections 2–4 of `2612.06298v1` are proved in Lean 4 ([`NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean)) and cross-checked in SymPy and Rust (`data/chats/Grassmannian-Nash-Equilibrium.md:727-1158`):

1. **Conic Chart (`lem:conic-chart`):** For $1 - c s^2 \neq 0$, setting $U = (1 + c s^2)/(1 - c s^2)$ and $V = 2s/(1 - c s^2)$ satisfies $U^2 - c V^2 = 1$ (`conic_norm_eq_one`) and $V/(U + 1) = s$ (`conic_inverse_round_trip`).
2. **Quadric Source Count (`lem:N-sources`):** With $L(N) = (N - 2)(N + 1)^2 + 2(N + 1) = N^3 - N$ and $H(N) = N^2(N - 1) + N(N + 1) = N^3 + N$, the doubled signed excess is identically:

   $$
   2 N^3 \bigl(H(N) - L(N)\bigr) - \bigl(H(N)(H(N)-1) - L(N)(L(N)-1)\bigr) = 2N.
   $$

   For $N = 15$, $L = 3360$, $H = 3390$, and $2(\|\mathcal{D}\| - \|\mathcal{E}\|) = 30$.
3. **Partial Involution (`lem:involution`) & Boundary Count (`prop:one-source`):** For $t \neq 0, 1 + t \neq 0$, $1/(1 + t^{-1}) = 1 - 1/(1 + t)$ (`involution_one_div_add_inv`), and $(N - 1)^2 - N(N - 2) = 1$ (`surviving_sources_eq_one`).
4. **Projective Charge Identity (`eq:charge`):** For integer $N \ge 1$ and centered lifts $s_i \equiv 2w_i - 1 \pmod N$ satisfying $-(N-1) \le 2s_i \le N-1$ and $w_1 + w_2 + w_3 \equiv 1 \pmod N$, there exists $k \in \{-1, 0, 1\}$ with $1 + s_1 + s_2 + s_3 = kN$ (`projective_charge_identity`). Verified exhaustively in Python over all $N^2$ triples for $N \in \{3, 5, 7, 9, 15\}$.
5. **Biquadratic Norm (`lem:biquadratic`):** Over any commutative ring $R$, the norm $\operatorname{norm}_A(x, y) = x^2 - a y^2$ in $A = R[u]/(u^2 - a)$ satisfies $\operatorname{norm}_A(pq) = \operatorname{norm}_A(p)\operatorname{norm}_A(q)$ (`normA_mul`) and $p \bar{p} = (\operatorname{norm}_A(p), 0)$ (`mulA_conjA`).

### 2.2 Red-Team Complexity Boundary

Checking these five elementary identities verifies the local algebraic consistency of the $\mathrm{EOL}$ graph construction; it does **not** certify polynomial-time factoring, nor does it audit the full $\operatorname{poly}(\log N)$ normal-form encoding and exact-vs-$\varepsilon$-Nash precision bounds. Accordingly, `defaultPendingBoundary` in [`NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean) explicitly sets `gameSizePolyLogN := false`, `payoffBitsPolyLogN := false`, and `claimsWorstCasePolyTimePPAD := false`.

---

## 3. Sato Grassmannian $\tau$-Function & Strong Mpemba–QFIM Warm-Start

Connecting to `Signals.SatoGrassmannian`, adjacent support swaps act as low-rank updates where orientation signs are tracked via the Schwinger 2-cocycle (`data/chats/Grassmannian-Nash-Equilibrium.md:1184-1242`). Before discrete minor certification, a Strong Mpemba EMA-blended softmax/replicator flow acts as a warm-start heuristic to propose candidate supports.

On **random uniform bimatrix games** (`data/chats/Grassmannian-Nash-Equilibrium.md:1449-1468`), the chat's honest red-team benchmark showed that support-node reduction is real ($124 \to 37$ nodes at $n = 12$), yet pure Python loop overhead (~21 ms fixed cost) made naive enumeration faster on tiny $n = 4, 8$ instances with early pure equilibria.

On **generalized Rock–Paper–Scissors** (odd $n$, no pure equilibrium, unique totally mixed NE at $x^* = y^* = (1/n, \dots, 1/n)$, shifted by $+2.0$ so $u = v = 2.0$), our Rust/`PyO3` kernel `py_nash_generalized_rps_warm_start` reproduces the chat's finding (`data/chats/Grassmannian-Nash-Equilibrium.md:1801-1822`): extracting candidate strategies directly from the warm-start weights ($x_i > 1/(4m)$, $y_j > 1/(4n)$) with no hardcoded full-support priority, it certifies the unique equilibrium on **node 1** for every tested $n \in \{3, 5, 7, 15, 25\}$ with max error $< 10^{-13}$ against $1/n$, reusing the single inverse per player inside `certify_support` (2 inversions rather than 4).

---

## 4. Division-Free $2 \times 2$ Spinor Phase Diagram & Reversible Grover Oracle

For a generic $2 \times 2$ bimatrix game $(A, B)$, setting

$$
w_{y,0} = a_{11} - a_{01}, \quad w_{y,1} = a_{00} - a_{10}, \qquad w_{x,0} = b_{11} - b_{10}, \quad w_{x,1} = b_{00} - b_{01}
$$

yields $(A w_y)_i = \det(A)$, $(B^T w_x)_j = \det(B)$, and zero Segre residual identically (`division_free_2x2_indifference_and_segre`). Sweeping the Battle-of-the-Sexes / coordination deformation $A = \mathrm{diag}(a_{00}, 1)$, $B = \mathrm{diag}(1, b_{11})$ over $[-2, 4]^2$ in Rust (`py_nash_sweep_2x2_phase_diagram`) reproduces the chat's exact zero Segre residual `0.00` across parameterized grids $32\times 32$, $64\times 64$, and $128\times 128$ (`data/chats/Grassmannian-Nash-Equilibrium.md:2852-2870`).

Using the Hadamard bit-width bound

$$
b = \left\lceil \log_2\!\left( k_{\max}^{k_{\max}/2}\, M_{\max}^{k_{\max}+1}\, (k_{\max}+1) + 1 \right) \right\rceil + 2,
$$

the bit-exact division-free integer oracle `ReversiblePluckerOracle` (using exact $O(k^3)$ fraction-free Bareiss determinants) in [`nash_equilibrium.py`](../sustainablefactory/nash_equilibrium.py) matches the Rust estimator `py_nash_grover_qubit_estimate` and the chat's check figures (`data/chats/Grassmannian-Nash-Equilibrium.md:3648-3698`):
- **Battle of the Sexes ($2\times 2$):** `75` logical qubits, `3` marked support states, Grover probability $\ge 0.94$ after $1$ iteration.
- **Rock–Paper–Scissors ($3\times 3$):** `84` logical qubits, unique marked state `[63]` (`|111⟩|111⟩`), Grover probability $\ge 0.99$ after $6$ iterations.

**Epistemic note:** Notice our `pytest` + Rust check-figure comparison caught a 1-qubit scratch-register discrepancy (`2b + 2` vs. `2b + max(m, n)`) during implementation, bringing Rust and Python into exact agreement at `84` qubits for $3\times 3$ RPS. These simulations verify logical oracle marking and idealized Grover amplification only; they do **not** include fault-tolerant surface-code overhead or reversible multiplier synthesis costs.

---

## 5. Multi-Equilibrium `G-EBR` + Slavnov–Gram DPP + Ihara–Selberg & Schwinger Cocycles

To discover multiple equilibria simultaneously rather than collapsing to a single basin, `gebr_dpp_multi_nash` combines (`data/chats/Grassmannian-Nash-Equilibrium.md:4056-4080`):
1. Smooth LogSumExp exploitability (`G-EBR`) energy;
2. Softmax simplex projection;
3. PSD Slavnov–Gram DPP repulsion $-\lambda \log\det(Z Z^T + \epsilon I)$ in Hellinger coordinates $Z_r = [\sqrt{x^{(r)}}, \sqrt{y^{(r)}}]/\sqrt{2}$;
4. NOCI cross-pollination of extracted supports followed by exact certification with a **`QCI` $\operatorname{do}()$-regret audit tuple** `(max_dev_regret, active_prob_margin, inactive_br_slack)`.

On Battle of the Sexes, Rust/`PyO3` finds all **3 certified equilibria** (both pure equilibria and the mixed equilibrium) with `max_dev_regret <= 1e-8` and `active_prob_margin > 0`.

For support-graph cycle diagnostics, `py_nash_ihara_bass_and_cocycles` verifies the Bass–Ihara formula on $K_4 \setminus \{e\}$ at $u = 0.25$ (`data/chats/Grassmannian-Nash-Equilibrium.md:4290`, `4708-4716`):
- $\det(I - uB) = (1 - u^2)^{|E|-|V|}\det(I - uA + u^2(D - I)) = 0.93091965$ (`bass_abs_diff < 1e-12`);
- Hashimoto non-backtracking spectral radius $\rho(B) \approx 1.521380$;
- On the 3-edge cycle with orientation signs $(-1, -1, +1)$, the **1-cocycle holonomy is $+1$** while the consecutive **Schwinger 2-cocycle product is $-1$** (also proved formally in Lean 4 as `holonomy_separation_3cycle`).

---

## 6. `QCI-GXC` Homotopy Continuation & Complex Plabic `VRC` Regularization

Inside a certified support cell with $A w = \mathbf{1}$ and first-order shift $A \Delta w = -\Delta A w$, Lean 4 theorem `gxc_first_order_shift_residual` proves exact quadratic truncation error:

$$
(A + \varepsilon \Delta A)(w + \varepsilon \Delta w) - \mathbf{1} = \varepsilon^2 (\Delta A \Delta w).
$$

Wrapping this predictor in a homotopy tracker with automatic Plabic square-move pivoting (`py_nash_gxc_homotopy_track`) across the chat's $4 \times 4$ phase transition (`data/chats/Grassmannian-Nash-Equilibrium.md:5679-5692`) triggers automatic support pivots and tracks to exact post-transition Nash equilibria with `drift_vs_cold < 1e-10`. Notably, our parameterized test at `steps = 200` and `steps = 1000` highlights multi-equilibrium branching: after strategy $2$ drops out, both the mixed equilibrium `([0, 1], [0, 1])` and the pure equilibrium `([1], [1])` are valid exact Nash equilibria, and step size governs which post-bifurcation branch the tracker selects.

For singular/degenerate strata such as $A_{\text{deg}} = \begin{pmatrix} 1 & 1 \\ 1 & 1 \end{pmatrix}$, `py_nash_plabic_vrc_probe` solves $(A + i \varepsilon I) w = \mathbf{1}$ via a real $2k \times 2k$ block system and recovers the symmetric real shadow `[0.5, 0.5]` with imaginary leakage $< 10^{-10}$ (`data/chats/Grassmannian-Nash-Equilibrium.md:5022-5033`).

---

## 7. Open Epistemic Boundaries & Non-Claims

1. **No worst-case $\mathsf{PPAD}$ or factoring speedup:** Neither Plücker minor enumeration, Mpemba–QFIM warm-starting, `G-EBR`/DPP, nor `QCI-GXC` homotopy breaks worst-case $\mathsf{PPAD}$-completeness or yields a polynomial-time integer factorization algorithm.
2. **Unchecked parts of `2612.06298v1`:** Only the five cited algebraic/combinatorial lemmas are formalized in Lean 4. Game-size scaling, payoff bit-complexity, and approximate-vs-exact Nash reduction guarantees remain outside verified theorems (`NashEquilibriumPendingBoundary`).
3. **Quantum resource boundary:** The reversible Grover oracle qubit counts (`75` for BoS, `84` for RPS) omit reversible multiplier ancilla trade-offs, $T$-gate counts, error correction, and `QCI`/`iQFT` state-preparation costs.

---

### Scholarly References

(ref-zampetakis2026)=
- Zampetakis, M. (2026). *Integer Factorization Reduces to Finding Nash Equilibrium*. Preprint `2612.06298v1`, `https://hexagonmath.org/2612.06298v1`.

(ref-dgp2006)=
- Daskalakis, C., Goldberg, P. W., & Papadimitriou, C. H. (2006). *The Complexity of Computing a Nash Equilibrium*. STOC 2006 / *SIAM J. Comput.* 39(1), 195–259.

(ref-cdt2009)=
- Chen, X., Deng, X., & Teng, S.-H. (2009). *Settling the Complexity of Computing Two-Player Nash Equilibria*. *J. ACM* 56(3), Article 14.

### BibTeX

```bibtex
@misc{chat_grassmannian_nash_equilibrium,
  author       = {Turner, Wesley and Google Gemini},
  title        = {Grassmannian Nash Equilibrium},
  year         = {2026},
  howpublished = {AI chat log},
  note         = {Source: data/chats/Grassmannian-Nash-Equilibrium.md, lines 1-5692}
}

@misc{zampetakis2026factoring,
  author       = {Zampetakis, Manolis},
  title        = {Integer Factorization Reduces to Finding Nash Equilibrium},
  year         = {2026},
  howpublished = {Preprint 2612.06298v1},
  url          = {https://hexagonmath.org/2612.06298v1}
}
```

### JSON-LD (`schema.org`)

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Grassmannian Nash Equilibria, Zampetakis (2612.06298v1) Algebraic Verification, and Certified Hybrid Solvers in Lean 4, Rust/PyO3, and Python/SymPy",
  "isBasedOn": [
    "data/chats/Grassmannian-Nash-Equilibrium.md"
  ],
  "dateModified": "2026-12-26"
}
```
