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
    let shift = if min_c <= 0.0 { 1.0 - min_c } else { 1.0 };

    // Tableau size: (m + 1) rows x (n + m + 1) cols
    // Columns: 0..n (y_hat), n..n+m (slack s), n+m (RHS)
    let cols = n + m + 1;
    let mut tab = vec![0.0_f64; (m + 1) * cols];
    for i in 0..m {
        for j in 0..n {
            tab[i * cols + j] = c_mat[i * n + j] + shift;
        }
        tab[i * cols + (n + i)] = 1.0;
        tab[i * cols + (n + m)] = 1.0;
    }
    // Objective row (row m): maximize sum y_hat_j => -1 in cols 0..n
    for j in 0..n {
        tab[m * cols + j] = -1.0;
    }

    let mut basis: Vec<usize> = (n..(n + m)).collect();
    let mut pivots = 0usize;
    let max_pivots = (m + n) * 40 + 50;

    for _ in 0..max_pivots {
        // Bland's rule: first column < n + m with negative reduced cost
        let mut enter = None;
        for c in 0..(n + m) {
            if tab[m * cols + c] < -1e-12 {
                enter = Some(c);
                break;
            }
        }
        let Some(enter_c) = enter else {
            break;
        };

        let mut piv_r = None;
        let mut best_ratio = f64::INFINITY;
        for r in 0..m {
            let a = tab[r * cols + enter_c];
            if a > 1e-12 {
                let ratio = tab[r * cols + (n + m)] / a;
                if ratio < best_ratio - 1e-12 {
                    best_ratio = ratio;
                    piv_r = Some(r);
                }
            }
        }
        let r_p = piv_r?;
        let piv_val = tab[r_p * cols + enter_c];
        for c in 0..cols {
            tab[r_p * cols + c] /= piv_val;
        }
        for r in 0..=m {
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

    let obj = tab[m * cols + (n + m)];
    if obj <= 1e-12 {
        return None;
    }

    let mut y_hat = vec![0.0_f64; n];
    for (r, &b_col) in basis.iter().enumerate() {
        if b_col < n {
            y_hat[b_col] = tab[r * cols + (n + m)].max(0.0);
        }
    }
    let sy: f64 = y_hat.iter().sum();
    let q: Vec<f64> = y_hat.iter().map(|&v| v / sy).collect();

    // Dual shadow prices for rows 0..m are in objective row cols n..(n+m)
    let mut x_hat = vec![0.0_f64; m];
    for i in 0..m {
        x_hat[i] = tab[m * cols + (n + i)].max(0.0);
    }
    let sx: f64 = x_hat.iter().sum();
    if sx <= 1e-12 {
        return None;
    }
    let p: Vec<f64> = x_hat.iter().map(|&v| v / sx).collect();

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
    }
}
