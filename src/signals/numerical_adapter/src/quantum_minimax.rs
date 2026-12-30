//! Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Program solvers.
//!
//! 1. Standard Tableau Simplex solver for zero-sum primal–dual LPs (`m × n`), returning
//!    primal `(p, u_primal)`, dual `(q, v_dual)`, and exact `duality_gap = |v_dual - u_primal|`.
//! 2. Yao's Principle audit comparing deterministic best-response against input distribution `q`
//!    and worst-case randomized cost of `p` against the minimax LP value `v*`.
//! 3. Grassmannian 2-level quantum minimax saddle (`Tr(ρ M)`) and Helstrom discrimination bound.

#[derive(Debug, Clone, PartialEq)]
pub struct ZeroSumLpResult {
    pub p: Vec<f64>,
    pub q: Vec<f64>,
    pub primal_val: f64,
    pub dual_val: f64,
    pub duality_gap: f64,
    pub pivots: usize,
}

/// Solve a zero-sum `m × n` matrix game `min_p max_q p^T C q = max_q min_p p^T C q`
/// via standard primal–dual tableau Simplex.
///
/// Shifts `C_hat = C + shift` so all entries are strictly positive (`> 1.0`), then solves:
///   maximize `∑ y_hat_j` subject to `C_hat y_hat ≤ 1_m, y_hat ≥ 0`
/// and reads the dual shadow prices `x_hat` from the terminal objective row.
pub fn solve_zero_sum_primal_dual_lp(
    c_mat: &[f64],
    m: usize,
    n: usize,
) -> Option<ZeroSumLpResult> {
    if m == 0 || n == 0 || c_mat.len() != m * n {
        return None;
    }
    let min_c = c_mat.iter().copied().fold(f64::INFINITY, f64::min);
    // Solve max sum p_hat s.t. (C^T + shift) p_hat <= 1 so p is row-minimizer
    // (max_j (p^T C)_j = v*) and dual q is column-maximizer (min_i (C q)_i = v*).
    let shift = if min_c <= 0.0 { 1.0 - min_c } else { 1.0 };

    // Tableau size: (n + 1) rows x (m + n + 1) cols
    // Columns: 0..m (p_hat), m..m+n (slack s), m+n (RHS)
    let cols = m + n + 1;
    let mut tab = vec![0.0_f64; (n + 1) * cols];
    for j in 0..n {
        for i in 0..m {
            tab[j * cols + i] = c_mat[i * n + j] + shift;
        }
        tab[j * cols + (m + j)] = 1.0;
        tab[j * cols + (m + n)] = 1.0;
    }
    // Objective row (row n): maximize sum p_hat_i => -1 in cols 0..m
    for i in 0..m {
        tab[n * cols + i] = -1.0;
    }

    let mut basis: Vec<usize> = (m..(m + n)).collect();
    let mut pivots = 0usize;
    let max_pivots = (m + n) * 40 + 50;

    for _ in 0..max_pivots {
        // Bland's rule: first column < m + n with negative reduced cost
        let mut enter = None;
        for c in 0..(m + n) {
            if tab[n * cols + c] < -1e-12 {
                enter = Some(c);
                break;
            }
        }
        let Some(enter_c) = enter else {
            break;
        };

        let mut piv_r = None;
        let mut best_ratio = f64::INFINITY;
        let mut best_basis = usize::MAX;
        for r in 0..n {
            let a = tab[r * cols + enter_c];
            if a > 1e-12 {
                let ratio = tab[r * cols + (m + n)] / a;
                if ratio < best_ratio - 1e-12
                    || ((ratio - best_ratio).abs() <= 1e-12 && basis[r] < best_basis)
                {
                    best_ratio = ratio;
                    best_basis = basis[r];
                    piv_r = Some(r);
                }
            }
        }
        let r_p = piv_r?;
        let piv_val = tab[r_p * cols + enter_c];
        for c in 0..cols {
            tab[r_p * cols + c] /= piv_val;
        }
        for r in 0..=n {
            if r == r_p {
                continue;
            }
            let f = tab[r * cols + enter_c];
            if f.abs() > 0.0 {
                for c in 0..cols {
                    let pv = tab[r_p * cols + c];
                    tab[r * cols + c] -= f * pv;
                }
            }
        }
        basis[r_p] = enter_c;
        pivots += 1;
    }

    let obj = tab[n * cols + (m + n)];
    if obj <= 1e-12 {
        return None;
    }

    let mut p_hat = vec![0.0_f64; m];
    for (r, &b_col) in basis.iter().enumerate() {
        if b_col < m {
            p_hat[b_col] = tab[r * cols + (m + n)].max(0.0);
        }
    }
    let sp: f64 = p_hat.iter().sum();
    if sp <= 1e-12 {
        return None;
    }
    let p: Vec<f64> = p_hat.iter().map(|&v| v / sp).collect();

    // Dual shadow prices for rows 0..n are in objective row cols m..(m+n)
    let mut q_hat = vec![0.0_f64; n];
    for j in 0..n {
        q_hat[j] = tab[n * cols + (m + j)].max(0.0);
    }
    let sq: f64 = q_hat.iter().sum();
    if sq <= 1e-12 {
        return None;
    }
    let q: Vec<f64> = q_hat.iter().map(|&v| v / sq).collect();

    // Compute exact primal upper bound max_j (p^T C)_j and dual lower bound min_i (C q)_i
    let mut primal_val = f64::NEG_INFINITY;
    for j in 0..n {
        let mut col_exp = 0.0;
        for i in 0..m {
            col_exp += p[i] * c_mat[i * n + j];
        }
        primal_val = primal_val.max(col_exp);
    }
    let mut dual_val = f64::INFINITY;
    for i in 0..m {
        let mut row_exp = 0.0;
        for j in 0..n {
            row_exp += c_mat[i * n + j] * q[j];
        }
        dual_val = dual_val.min(row_exp);
    }

    Some(ZeroSumLpResult {
        p,
        q,
        primal_val,
        dual_val,
        duality_gap: (primal_val - dual_val).abs(),
        pivots,
    })
}

#[derive(Debug, Clone, PartialEq)]
pub struct YaoAuditResult {
    pub best_det_against_q: f64,
    pub bilinear_expected: f64,
    pub worst_input_for_p: f64,
    pub minimax_v_star: f64,
    pub yao_inequality_holds: bool,
}

/// Audit Yao's Principle for randomized algorithm `p` and input distribution `q`
/// against the exact LP minimax value `v*`.
pub fn yao_principle_audit(
    c_mat: &[f64],
    m: usize,
    n: usize,
    p_rand: &[f64],
    q_dist: &[f64],
) -> Option<YaoAuditResult> {
    if p_rand.len() != m || q_dist.len() != n {
        return None;
    }
    let lp = solve_zero_sum_primal_dual_lp(c_mat, m, n)?;
    let mut best_det_against_q = f64::INFINITY;
    let mut bilinear_expected = 0.0;
    for i in 0..m {
        let mut row_exp = 0.0;
        for j in 0..n {
            row_exp += c_mat[i * n + j] * q_dist[j];
        }
        best_det_against_q = best_det_against_q.min(row_exp);
        bilinear_expected += p_rand[i] * row_exp;
    }
    let mut worst_input_for_p = f64::NEG_INFINITY;
    for j in 0..n {
        let mut col_exp = 0.0;
        for i in 0..m {
            col_exp += p_rand[i] * c_mat[i * n + j];
        }
        worst_input_for_p = worst_input_for_p.max(col_exp);
    }
    let yao_inequality_holds = best_det_against_q <= bilinear_expected + 1e-10
        && bilinear_expected <= worst_input_for_p + 1e-10
        && best_det_against_q <= lp.dual_val + 1e-8
        && lp.primal_val <= worst_input_for_p + 1e-8;

    Some(YaoAuditResult {
        best_det_against_q,
        bilinear_expected,
        worst_input_for_p,
        minimax_v_star: 0.5 * (lp.primal_val + lp.dual_val),
        yao_inequality_holds,
    })
}

#[derive(Debug, Clone, PartialEq)]
pub struct QuantumMinimaxResult {
    pub w_star: f64,
    pub q_star: f64,
    pub trace_v_star: f64,
    pub lp_duality_gap: f64,
    pub helstrom_error: f64,
}

/// Grassmannian 2-level quantum minimax saddle (`Tr(ρ(w) M(q))`) + Helstrom error.
pub fn grassmannian_quantum_minimax_2x2(
    a: f64,
    b: f64,
    c: f64,
    d: f64,
    theta_helstrom: f64,
) -> Option<QuantumMinimaxResult> {
    let lp = solve_zero_sum_primal_dual_lp(&[a, b, c, d], 2, 2)?;
    let helstrom_error = 0.5 * (1.0 - theta_helstrom.sin().abs());
    Some(QuantumMinimaxResult {
        w_star: lp.p[0],
        q_star: lp.q[0],
        trace_v_star: 0.5 * (lp.primal_val + lp.dual_val),
        lp_duality_gap: lp.duality_gap,
        helstrom_error,
    })
}

// ============================================================================
// General N x N Optimization Interface & Applications
// ============================================================================

/// Reusable trait for any `m × n` minimax / zero-sum solver backend.
pub trait MinimaxSolver {
    fn name(&self) -> &'static str;
    fn solve_minimax(&self, c_mat: &[f64], m: usize, n: usize) -> Option<ZeroSumLpResult>;
}

/// Primal–Dual Tableau Simplex backend (handles arbitrary `m × n`).
pub struct SimplexLpSolver;

impl MinimaxSolver for SimplexLpSolver {
    fn name(&self) -> &'static str {
        "simplex_lp"
    }
    fn solve_minimax(&self, c_mat: &[f64], m: usize, n: usize) -> Option<ZeroSumLpResult> {
        solve_zero_sum_primal_dual_lp(c_mat, m, n)
    }
}

/// Grassmannian `G-EBR` + Slavnov–Gram DPP + Plücker-minor exact certification backend
/// on `(C, -C)` for arbitrary `m × n`.
pub struct GrassmannianPluckerSolver;

impl MinimaxSolver for GrassmannianPluckerSolver {
    fn name(&self) -> &'static str {
        "grassmannian_plucker"
    }
    fn solve_minimax(&self, c_mat: &[f64], m: usize, n: usize) -> Option<ZeroSumLpResult> {
        // Note: gebr_dpp_multi_nash maximizes player 1's A and player 2's B;
        // for row-minimizer on C, set A = -C, B = C.
        let a: Vec<f64> = c_mat.iter().map(|&v| -v).collect();
        let res = crate::grassmannian_nash::gebr_dpp_multi_nash(
            &a, c_mat, m, n, 8, 450, 0.12, 0.04, 1e-3, 1e-8,
        );
        let eq = res.equilibria.first()?;
        let mut primal_val = f64::NEG_INFINITY;
        for j in 0..n {
            let mut col = 0.0;
            for i in 0..m {
                col += eq.x[i] * c_mat[i * n + j];
            }
            primal_val = primal_val.max(col);
        }
        let mut dual_val = f64::INFINITY;
        for i in 0..m {
            let mut row = 0.0;
            for j in 0..n {
                row += c_mat[i * n + j] * eq.y[j];
            }
            dual_val = dual_val.min(row);
        }
        Some(ZeroSumLpResult {
            p: eq.x.clone(),
            q: eq.y.clone(),
            primal_val,
            dual_val,
            duality_gap: (primal_val - dual_val).abs(),
            pivots: res.iters_run,
        })
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct GeneralLpResult {
    pub x: Vec<f64>,
    pub dual_shadow: Vec<f64>,
    pub primal_obj: f64,
    pub dual_obj: f64,
    pub duality_gap: f64,
    pub pivots: usize,
}

/// General-purpose standard-form Linear Program solver:
///   maximize `c^T x` subject to `A x <= b`, `x >= 0` (with `b >= 0`).
pub fn solve_general_standard_lp(
    c_obj: &[f64],
    a_ub: &[f64],
    b_ub: &[f64],
    m_con: usize,
    n_var: usize,
) -> Option<GeneralLpResult> {
    if c_obj.len() != n_var || b_ub.len() != m_con || a_ub.len() != m_con * n_var {
        return None;
    }
    if b_ub.iter().any(|&bi| bi < -1e-12) {
        return None;
    }
    let cols = n_var + m_con + 1;
    let mut tab = vec![0.0_f64; (m_con + 1) * cols];
    for i in 0..m_con {
        for j in 0..n_var {
            tab[i * cols + j] = a_ub[i * n_var + j];
        }
        tab[i * cols + (n_var + i)] = 1.0;
        tab[i * cols + (n_var + m_con)] = b_ub[i];
    }
    for j in 0..n_var {
        tab[m_con * cols + j] = -c_obj[j];
    }

    let mut basis: Vec<usize> = (n_var..(n_var + m_con)).collect();
    let mut pivots = 0usize;
    let max_pivots = (m_con + n_var) * 40 + 50;

    for _ in 0..max_pivots {
        let mut enter = None;
        for c in 0..(n_var + m_con) {
            if tab[m_con * cols + c] < -1e-12 {
                enter = Some(c);
                break;
            }
        }
        let Some(enter_c) = enter else {
            break;
        };
        let mut piv_r = None;
        let mut best_ratio = f64::INFINITY;
        let mut best_basis = usize::MAX;
        for r in 0..m_con {
            let a = tab[r * cols + enter_c];
            if a > 1e-12 {
                let ratio = tab[r * cols + (n_var + m_con)] / a;
                if ratio < best_ratio - 1e-12
                    || ((ratio - best_ratio).abs() <= 1e-12 && basis[r] < best_basis)
                {
                    best_ratio = ratio;
                    best_basis = basis[r];
                    piv_r = Some(r);
                }
            }
        }
        let r_p = piv_r?;
        let piv_val = tab[r_p * cols + enter_c];
        for c in 0..cols {
            tab[r_p * cols + c] /= piv_val;
        }
        for r in 0..=m_con {
            if r == r_p {
                continue;
            }
            let f = tab[r * cols + enter_c];
            if f.abs() > 0.0 {
                for c in 0..cols {
                    let pv = tab[r_p * cols + c];
                    tab[r * cols + c] -= f * pv;
                }
            }
        }
        basis[r_p] = enter_c;
        pivots += 1;
    }

    let mut x = vec![0.0_f64; n_var];
    for (r, &b_col) in basis.iter().enumerate() {
        if b_col < n_var {
            x[b_col] = tab[r * cols + (n_var + m_con)].max(0.0);
        }
    }
    let mut dual_shadow = vec![0.0_f64; m_con];
    for i in 0..m_con {
        dual_shadow[i] = tab[m_con * cols + (n_var + i)].max(0.0);
    }
    let primal_obj: f64 = c_obj.iter().zip(x.iter()).map(|(&ci, &xi)| ci * xi).sum();
    let dual_obj: f64 = b_ub.iter().zip(dual_shadow.iter()).map(|(&bi, &yi)| bi * yi).sum();
    Some(GeneralLpResult {
        x,
        dual_shadow,
        primal_obj,
        dual_obj,
        duality_gap: (primal_obj - dual_obj).abs(),
        pivots,
    })
}

#[derive(Debug, Clone, PartialEq)]
pub struct RobustPortfolioResult {
    pub weights: Vec<f64>,
    pub scenario_mix: Vec<f64>,
    pub worst_case_return: f64,
    pub duality_gap: f64,
}

/// Robust Minimax Portfolio Optimization over `n_assets × n_scenarios` return matrix `R`:
///   `max_{w ∈ Δ} min_{q ∈ Δ} w^T R q`.
pub fn solve_robust_portfolio_minimax(
    returns_mat: &[f64],
    n_assets: usize,
    n_scenarios: usize,
    solver: &dyn MinimaxSolver,
) -> Option<RobustPortfolioResult> {
    if returns_mat.len() != n_assets * n_scenarios {
        return None;
    }
    // Negate returns so row-minimizer maximizes worst-case return
    let loss_mat: Vec<f64> = returns_mat.iter().map(|&r| -r).collect();
    let lp = solver.solve_minimax(&loss_mat, n_assets, n_scenarios)?;
    Some(RobustPortfolioResult {
        weights: lp.p,
        scenario_mix: lp.q,
        worst_case_return: -0.5 * (lp.primal_val + lp.dual_val),
        duality_gap: lp.duality_gap,
    })
}

#[derive(Debug, Clone, PartialEq)]
pub struct QuantumMinimaxNResult {
    pub w_star: Vec<f64>,
    pub q_star: Vec<f64>,
    pub trace_v_star: f64,
    pub lp_duality_gap: f64,
    pub helstrom_error: f64,
}

/// Arbitrary `N × N` Grassmannian density-matrix minimax saddle + Helstrom error.
pub fn grassmannian_quantum_minimax_nxn(
    c_mat: &[f64],
    n: usize,
    theta_helstrom: f64,
) -> Option<QuantumMinimaxNResult> {
    let lp = solve_zero_sum_primal_dual_lp(c_mat, n, n)?;
    let helstrom_error = 0.5 * (1.0 - theta_helstrom.sin().abs());
    Some(QuantumMinimaxNResult {
        w_star: lp.p,
        q_star: lp.q,
        trace_v_star: 0.5 * (lp.primal_val + lp.dual_val),
        lp_duality_gap: lp.duality_gap,
        helstrom_error,
    })
}

#[derive(Debug, Clone, PartialEq)]
pub struct CausalDoPortfolioResult {
    pub jev_worst_case_return: f64,
    pub do_worst_case_return: f64,
    pub do_weights: Vec<f64>,
    pub jev_weights: Vec<f64>,
    pub causal_gap: f64,
}

/// Compare observational (`JEV`) vs. Pearl `do(·)`-deconfounded robust minimax portfolio
/// allocation across `n_assets × n_scenarios` return matrices.
pub fn solve_causal_do_robust_portfolio(
    returns_obs: &[f64],
    returns_do: &[f64],
    n_assets: usize,
    n_scenarios: usize,
) -> Option<CausalDoPortfolioResult> {
    let jev = solve_robust_portfolio_minimax(returns_obs, n_assets, n_scenarios, &SimplexLpSolver)?;
    let cdo = solve_robust_portfolio_minimax(returns_do, n_assets, n_scenarios, &SimplexLpSolver)?;
    Some(CausalDoPortfolioResult {
        jev_worst_case_return: jev.worst_case_return,
        do_worst_case_return: cdo.worst_case_return,
        do_weights: cdo.weights,
        jev_weights: jev.weights,
        causal_gap: (cdo.worst_case_return - jev.worst_case_return).abs(),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_zero_sum_lp_yao_and_quantum_minimax() {
        // Canonical asymmetric 2x2 Yao witness: [[1, 3], [2, 1]] -> p=(1/3, 2/3), q=(2/3, 1/3), v*=5/3
        let c_yao = [1.0, 3.0, 2.0, 1.0];
        let lp = solve_zero_sum_primal_dual_lp(&c_yao, 2, 2).unwrap();
        assert!(lp.duality_gap < 1e-12);
        assert!((lp.primal_val - 5.0 / 3.0).abs() < 1e-12);
        assert!((lp.p[0] - 1.0 / 3.0).abs() < 1e-12);
        assert!((lp.q[0] - 2.0 / 3.0).abs() < 1e-12);

        let yao = yao_principle_audit(&c_yao, 2, 2, &[0.5, 0.5], &[0.5, 0.5]).unwrap();
        assert!(yao.yao_inequality_holds);
        assert!(yao.best_det_against_q <= yao.minimax_v_star);
        assert!(yao.minimax_v_star <= yao.worst_input_for_p);

        // 3x3 Rock-Paper-Scissors LP: v* = 0, p = q = (1/3, 1/3, 1/3)
        let rps = [0.0, -1.0, 1.0, 1.0, 0.0, -1.0, -1.0, 1.0, 0.0];
        let lp_rps = solve_zero_sum_primal_dual_lp(&rps, 3, 3).unwrap();
        assert!(lp_rps.duality_gap < 1e-12);
        assert!(lp_rps.primal_val.abs() < 1e-12);

        // Helstrom orthogonal states (theta = pi/2) -> P_err = 0
        let qm = grassmannian_quantum_minimax_2x2(1.0, 3.0, 2.0, 1.0, std::f64::consts::FRAC_PI_2).unwrap();
        assert!(qm.helstrom_error.abs() < 1e-12);
        assert!((qm.trace_v_star - 5.0 / 3.0).abs() < 1e-12);

        // 4x4 Zero-Sum & General LP & Robust Portfolio via MinimaxSolver trait
        let mat4 = [
            0.0, 2.0, -1.0, 1.0,
            -2.0, 0.0, 3.0, -1.0,
            1.0, -3.0, 0.0, 2.0,
            -1.0, 1.0, -2.0, 0.0,
        ];
        let lp4 = SimplexLpSolver.solve_minimax(&mat4, 4, 4).unwrap();
        assert!(lp4.duality_gap < 1e-11);
        assert!(lp4.primal_val.abs() < 1e-11);

        let qm4 = grassmannian_quantum_minimax_nxn(&mat4, 4, std::f64::consts::FRAC_PI_6).unwrap();
        assert!(qm4.lp_duality_gap < 1e-11);
        assert!((qm4.helstrom_error - 0.25).abs() < 1e-12);

        // General LP: max 3x1 + 2x2 s.t. x1 + x2 <= 4, 2x1 + x2 <= 5 -> x=(1,3), obj=9
        let glp = solve_general_standard_lp(&[3.0, 2.0], &[1.0, 1.0, 2.0, 1.0], &[4.0, 5.0], 2, 2).unwrap();
        assert!(glp.duality_gap < 1e-11);
        assert!((glp.primal_obj - 9.0).abs() < 1e-11);

        // Robust 3-asset x 3-scenario portfolio
        let rets = [0.10, -0.02, 0.05, 0.02, 0.09, 0.04, 0.04, 0.05, 0.08];
        let port = solve_robust_portfolio_minimax(&rets, 3, 3, &SimplexLpSolver).unwrap();
        assert!(port.duality_gap < 1e-11);
        assert!(port.worst_case_return > 0.03);
    }
}
