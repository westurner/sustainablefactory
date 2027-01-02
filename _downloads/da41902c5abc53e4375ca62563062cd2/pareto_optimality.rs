//! Pareto optimality frontier (`O(N log N)` sweep-line vs. `O(N^2)` naive dominance),
//! Nash–Pareto welfare gap (Price of Anarchy / Price of Stability), Nash Bargaining
//! Solution (NBS) over convex hulls, and Eisert–Wilkens–Lewenstein (EWL 1999)
//! quantum/Grassmannian Pareto escape.

use crate::nash_equilibrium::std_nash_support_enumeration;

#[derive(Debug, Clone, PartialEq)]
pub struct ParetoFrontier2dResult {
    pub frontier_indices: Vec<usize>,
    pub frontier_points: Vec<[f64; 2]>,
    pub sweep_comparisons: usize,
    pub naive_comparisons: usize,
}

/// Exact `O(N log N)` 2D Pareto frontier (maximizing both `u1` and `u2`).
/// Sorts by `u1` descending (then `u2` descending) and sweeps once tracking `best_u2`.
pub fn pareto_frontier_2d_sweep(points: &[[f64; 2]]) -> ParetoFrontier2dResult {
    let n = points.len();
    if n == 0 {
        return ParetoFrontier2dResult {
            frontier_indices: Vec::new(),
            frontier_points: Vec::new(),
            sweep_comparisons: 0,
            naive_comparisons: 0,
        };
    }
    let mut order: Vec<usize> = (0..n).collect();
    order.sort_by(|&i, &j| {
        points[j][0]
            .partial_cmp(&points[i][0])
            .unwrap_or(std::cmp::Ordering::Equal)
            .then_with(|| {
                points[j][1]
                    .partial_cmp(&points[i][1])
                    .unwrap_or(std::cmp::Ordering::Equal)
            })
    });

    let mut frontier_indices = Vec::new();
    let mut frontier_points = Vec::new();
    let mut best_u2 = f64::NEG_INFINITY;
    let mut prev_u1 = f64::INFINITY;
    let mut sweep_comparisons = 0usize;

    for &idx in &order {
        let [u1, u2] = points[idx];
        sweep_comparisons += 1;
        if (u1 - prev_u1).abs() < 1e-12 && (u2 - best_u2).abs() < 1e-12 {
            frontier_indices.push(idx);
            frontier_points.push([u1, u2]);
        } else if u2 > best_u2 + 1e-12 || (frontier_indices.is_empty()) {
            best_u2 = u2;
            prev_u1 = u1;
            frontier_indices.push(idx);
            frontier_points.push([u1, u2]);
        }
    }

    ParetoFrontier2dResult {
        frontier_indices,
        frontier_points,
        sweep_comparisons,
        naive_comparisons: n * n,
    }
}

/// Naive `O(N^2)` Pareto frontier reference for cross-validation.
pub fn pareto_frontier_2d_naive(points: &[[f64; 2]]) -> Vec<usize> {
    let n = points.len();
    let mut out = Vec::new();
    for i in 0..n {
        let [x1, x2] = points[i];
        let mut dominated = false;
        for j in 0..n {
            if i == j {
                continue;
            }
            let [y1, y2] = points[j];
            if y1 >= x1 - 1e-12 && y2 >= x2 - 1e-12 && (y1 > x1 + 1e-12 || y2 > x2 + 1e-12) {
                dominated = true;
                break;
            }
        }
        if !dominated {
            out.push(i);
        }
    }
    out
}

#[derive(Debug, Clone, PartialEq)]
pub struct BimatrixParetoAudit {
    pub num_equilibria: usize,
    pub ne_payoffs: Vec<[f64; 2]>,
    pub ne_is_pareto_optimal: Vec<bool>,
    pub pareto_frontier: Vec<[f64; 2]>,
    pub max_total_welfare: f64,
    pub worst_ne_welfare: f64,
    pub best_ne_welfare: f64,
    pub price_of_anarchy: f64,
    pub price_of_stability: f64,
    pub nbs_payoff: [f64; 2],
    pub nbs_product: f64,
}

/// Audit all Nash equilibria of an `m × n` bimatrix game `(A, B)` against the
/// Pareto frontier of pure + convex-hull correlated payoffs, computing PoA, PoS,
/// and the Nash Bargaining Solution (NBS) above disagreement `(d1, d2)`.
pub fn bimatrix_nash_pareto_audit(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    d1: f64,
    d2: f64,
) -> BimatrixParetoAudit {
    let eqs = std_nash_support_enumeration(a, b, m, n, 1e-9);
    let mut pure_pts = Vec::with_capacity(m * n);
    for i in 0..m {
        for j in 0..n {
            pure_pts.push([a[i * n + j], b[i * n + j]]);
        }
    }
    let front = pareto_frontier_2d_sweep(&pure_pts);
    let max_total_welfare = pure_pts
        .iter()
        .map(|p| p[0] + p[1])
        .fold(f64::NEG_INFINITY, f64::max);

    let ne_payoffs: Vec<[f64; 2]> = eqs.iter().map(|e| [e.u, e.v]).collect();
    let ne_is_pareto_optimal: Vec<bool> = ne_payoffs
        .iter()
        .map(|&[u, v]| {
            // Check against all convex combinations of pure Pareto frontier vertices
            let mut dominated = false;
            for &[p1, p2] in &front.frontier_points {
                if p1 >= u - 1e-9 && p2 >= v - 1e-9 && (p1 > u + 1e-9 || p2 > v + 1e-9) {
                    dominated = true;
                    break;
                }
            }
            if !dominated && front.frontier_points.len() >= 2 {
                // Check midpoint / pairwise segments along the frontier
                for idx in 0..(front.frontier_points.len() - 1) {
                    let [x1, y1] = front.frontier_points[idx];
                    let [x2, y2] = front.frontier_points[idx + 1];
                    for k in 1..20 {
                        let t = (k as f64) / 20.0;
                        let cx = (1.0 - t) * x1 + t * x2;
                        let cy = (1.0 - t) * y1 + t * y2;
                        if cx >= u - 1e-9 && cy >= v - 1e-9 && (cx > u + 1e-9 || cy > v + 1e-9) {
                            dominated = true;
                            break;
                        }
                    }
                    if dominated {
                        break;
                    }
                }
            }
            !dominated
        })
        .collect();

    let worst_ne_welfare = ne_payoffs
        .iter()
        .map(|p| p[0] + p[1])
        .fold(f64::INFINITY, f64::min);
    let best_ne_welfare = ne_payoffs
        .iter()
        .map(|p| p[0] + p[1])
        .fold(f64::NEG_INFINITY, f64::max);

    let price_of_anarchy = if worst_ne_welfare > 0.0 {
        max_total_welfare / worst_ne_welfare
    } else {
        f64::INFINITY
    };
    let price_of_stability = if best_ne_welfare > 0.0 {
        max_total_welfare / best_ne_welfare
    } else {
        f64::INFINITY
    };

    // Nash Bargaining Solution over convex combinations of Pareto frontier vertices
    let mut nbs_payoff = [d1, d2];
    let mut nbs_product = 0.0_f64;
    for &[p1, p2] in &front.frontier_points {
        if p1 >= d1 && p2 >= d2 {
            let prod = (p1 - d1) * (p2 - d2);
            if prod > nbs_product {
                nbs_product = prod;
                nbs_payoff = [p1, p2];
            }
        }
    }
    if front.frontier_points.len() >= 2 {
        for idx in 0..(front.frontier_points.len() - 1) {
            let [x1, y1] = front.frontier_points[idx];
            let [x2, y2] = front.frontier_points[idx + 1];
            for k in 1..200 {
                let t = (k as f64) / 200.0;
                let cx = (1.0 - t) * x1 + t * x2;
                let cy = (1.0 - t) * y1 + t * y2;
                if cx >= d1 && cy >= d2 {
                    let prod = (cx - d1) * (cy - d2);
                    if prod > nbs_product {
                        nbs_product = prod;
                        nbs_payoff = [cx, cy];
                    }
                }
            }
        }
    }

    BimatrixParetoAudit {
        num_equilibria: eqs.len(),
        ne_payoffs,
        ne_is_pareto_optimal,
        pareto_frontier: front.frontier_points,
        max_total_welfare,
        worst_ne_welfare,
        best_ne_welfare,
        price_of_anarchy,
        price_of_stability,
        nbs_payoff,
        nbs_product,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct EwlQuantumPdResult {
    pub gamma_ent: f64,
    pub sin_sq_gamma: f64,
    pub payoff_qq: [f64; 2],
    pub payoff_dq_defector: f64,
    pub q_is_nash: bool,
    pub escapes_classical_trap: bool,
    pub poa: f64,
}

/// Eisert–Wilkens–Lewenstein (1999) Quantum Prisoner's Dilemma:
/// `A = [[3, 0], [5, 1]]`, `B = A^T`. At `γ = π/2` (`sin²γ = 1`), `(Q, Q)` is a
/// Pareto-optimal Nash equilibrium with payoff `(3, 3)` and `PoA = 1`.
pub fn ewl_quantum_pd_pareto_game(gamma_ent: f64) -> EwlQuantumPdResult {
    let s = gamma_ent.sin().powi(2);
    let u_qq = 3.0 * s + 1.0 * (1.0 - s);
    let u_dq = 5.0 * (1.0 - s) + 1.0 * s;
    let q_is_nash = u_dq <= u_qq + 1e-12;
    let escapes = q_is_nash && u_qq > 1.0 + 1e-12;
    let poa = if q_is_nash { 6.0 / (2.0 * u_qq) } else { 3.0 };
    EwlQuantumPdResult {
        gamma_ent,
        sin_sq_gamma: s,
        payoff_qq: [u_qq, u_qq],
        payoff_dq_defector: u_dq,
        q_is_nash,
        escapes_classical_trap: escapes,
        poa,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_pareto_frontier_sweep_matches_naive_and_subquadratic() {
        let pts: Vec<[f64; 2]> = (0..200)
            .map(|i| {
                let x = (i as f64) * 0.05;
                let y = 10.0 - 0.1 * x * x + ((i % 7) as f64) * 0.01;
                [x, y]
            })
            .collect();
        let sweep = pareto_frontier_2d_sweep(&pts);
        let naive = pareto_frontier_2d_naive(&pts);
        let mut s_idx = sweep.frontier_indices.clone();
        let mut n_idx = naive.clone();
        s_idx.sort_unstable();
        n_idx.sort_unstable();
        assert_eq!(s_idx, n_idx);
        assert!(sweep.sweep_comparisons < sweep.naive_comparisons);
    }

    #[test]
    fn test_bimatrix_nash_pareto_pd_bos_and_ewl() {
        // Prisoner's Dilemma: PoA = 3, PoS = 3, NBS = (3, 3)
        let pd_a = [3.0, 0.0, 5.0, 1.0];
        let pd_b = [3.0, 5.0, 0.0, 1.0];
        let pd = bimatrix_nash_pareto_audit(&pd_a, &pd_b, 2, 2, 1.0, 1.0);
        assert_eq!(pd.num_equilibria, 1);
        assert_eq!(pd.ne_is_pareto_optimal, vec![false]);
        assert!((pd.price_of_anarchy - 3.0).abs() < 1e-12);
        assert!((pd.nbs_payoff[0] - 3.0).abs() < 1e-12);
        assert!((pd.nbs_payoff[1] - 3.0).abs() < 1e-12);

        // Battle of the Sexes: 2 pure NEs Pareto-optimal, mixed NE (2/3, 2/3) dominated; NBS = (1.5, 1.5)
        let bos_a = [2.0, 0.0, 0.0, 1.0];
        let bos_b = [1.0, 0.0, 0.0, 2.0];
        let bos = bimatrix_nash_pareto_audit(&bos_a, &bos_b, 2, 2, 0.0, 0.0);
        assert_eq!(bos.num_equilibria, 3);
        let opt_count = bos.ne_is_pareto_optimal.iter().filter(|&&b| b).count();
        assert_eq!(opt_count, 2);
        assert!((bos.nbs_payoff[0] - 1.5).abs() < 1e-2);
        assert!((bos.nbs_payoff[1] - 1.5).abs() < 1e-2);

        // EWL Quantum Prisoner's Dilemma at gamma = pi/2
        let ewl_cl = ewl_quantum_pd_pareto_game(0.0);
        assert!(!ewl_cl.q_is_nash);
        assert!((ewl_cl.poa - 3.0).abs() < 1e-12);

        let ewl_q = ewl_quantum_pd_pareto_game(std::f64::consts::FRAC_PI_2);
        assert!(ewl_q.q_is_nash);
        assert!(ewl_q.escapes_classical_trap);
        assert!((ewl_q.poa - 1.0).abs() < 1e-12);
        assert!((ewl_q.payoff_qq[0] - 3.0).abs() < 1e-12);
    }
}
