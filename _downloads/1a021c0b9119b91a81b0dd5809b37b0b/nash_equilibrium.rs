//! Standard (classical textbook) 2-player bimatrix Nash equilibrium solvers:
//! 1. Support Enumeration with standard Gaussian elimination on linear indifference systems.
//! 2. Lemke–Howson complementary-pivoting algorithm on shifted positive payoff tableaux.
//! 3. Discrete Fictitious Play (empirical best-response dynamics).
//! 4. Exact best-response deviation regret verification.
//!
//! For the Grassmannian Plücker-minor, QFIM–Mpemba, G-EBR/DPP, Ihara–Selberg, and QCI-GXC
//! solvers, see `crate::grassmannian_nash`.

#[derive(Debug, Clone, PartialEq)]
pub struct StdNashEquilibrium {
    pub s1: Vec<usize>,
    pub s2: Vec<usize>,
    pub x: Vec<f64>,
    pub y: Vec<f64>,
    pub u: f64,
    pub v: f64,
    pub max_dev_regret: f64,
}

/// Solve an `n × n` linear system `M * x = rhs` via Gaussian elimination with partial pivoting.
fn solve_linear_system(n: usize, mat: &[f64], rhs: &[f64], tol: f64) -> Option<Vec<f64>> {
    let mut a = vec![0.0_f64; n * (n + 1)];
    for r in 0..n {
        for c in 0..n {
            a[r * (n + 1) + c] = mat[r * n + c];
        }
        a[r * (n + 1) + n] = rhs[r];
    }
    for col in 0..n {
        let mut piv = col;
        let mut max_v = a[col * (n + 1) + col].abs();
        for r in (col + 1)..n {
            let v = a[r * (n + 1) + col].abs();
            if v > max_v {
                max_v = v;
                piv = r;
            }
        }
        if max_v < tol {
            return None;
        }
        if piv != col {
            for j in col..=n {
                a.swap(col * (n + 1) + j, piv * (n + 1) + j);
            }
        }
        let diag = a[col * (n + 1) + col];
        for r in (col + 1)..n {
            let f = a[r * (n + 1) + col] / diag;
            for j in col..=n {
                a[r * (n + 1) + j] -= f * a[col * (n + 1) + j];
            }
        }
    }
    let mut x = vec![0.0_f64; n];
    for r in (0..n).rev() {
        let mut s = a[r * (n + 1) + n];
        for c in (r + 1)..n {
            s -= a[r * (n + 1) + c] * x[c];
        }
        x[r] = s / a[r * (n + 1) + r];
    }
    Some(x)
}

fn combinations_of(n: usize, k: usize) -> Vec<Vec<usize>> {
    let mut out = Vec::new();
    let mut cur = Vec::with_capacity(k);
    fn dfs(start: usize, n: usize, k: usize, cur: &mut Vec<usize>, out: &mut Vec<Vec<usize>>) {
        if cur.len() == k {
            out.push(cur.clone());
            return;
        }
        for i in start..=(n - (k - cur.len())) {
            cur.push(i);
            dfs(i + 1, n, k, cur, out);
            cur.pop();
        }
    }
    if k > 0 && k <= n {
        dfs(0, n, k, &mut cur, &mut out);
    }
    out
}

/// Compute `(u, v, max_dev_regret)` for a strategy pair `(x, y)` on `(A, B)`.
pub fn std_nash_verify_regret(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    x: &[f64],
    y: &[f64],
) -> (f64, f64, f64) {
    let mut ay = vec![0.0_f64; m];
    for i in 0..m {
        for j in 0..n {
            ay[i] += a[i * n + j] * y[j];
        }
    }
    let mut btx = vec![0.0_f64; n];
    for j in 0..n {
        for i in 0..m {
            btx[j] += b[i * n + j] * x[i];
        }
    }
    let u: f64 = x.iter().zip(ay.iter()).map(|(&xi, &ayi)| xi * ayi).sum();
    let v: f64 = y.iter().zip(btx.iter()).map(|(&yj, &btxj)| yj * btxj).sum();
    let max_ay = ay.iter().copied().fold(f64::NEG_INFINITY, f64::max);
    let max_btx = btx.iter().copied().fold(f64::NEG_INFINITY, f64::max);
    let reg1 = (max_ay - u).max(0.0);
    let reg2 = (max_btx - v).max(0.0);
    (u, v, reg1.max(reg2))
}

/// Standard support-enumeration solver for non-degenerate `m × n` bimatrix games `(A, B)`
/// using Gaussian elimination on the linear indifference systems.
pub fn std_nash_support_enumeration(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    tol: f64,
) -> Vec<StdNashEquilibrium> {
    let min_a = a.iter().copied().fold(f64::INFINITY, f64::min);
    let min_b = b.iter().copied().fold(f64::INFINITY, f64::min);
    let shift_a = if min_a <= 0.0 { 1.0 - min_a } else { 0.0 };
    let shift_b = if min_b <= 0.0 { 1.0 - min_b } else { 0.0 };

    let mut eqs = Vec::new();
    let max_k = m.min(n);
    for k in 1..=max_k {
        let s1_list = combinations_of(m, k);
        let s2_list = combinations_of(n, k);
        for s1 in &s1_list {
            for s2 in &s2_list {
                let mut a_sub = vec![0.0_f64; k * k];
                let mut bt_sub = vec![0.0_f64; k * k];
                for (ii, &i) in s1.iter().enumerate() {
                    for (jj, &j) in s2.iter().enumerate() {
                        a_sub[ii * k + jj] = a[i * n + j] + shift_a;
                        bt_sub[jj * k + ii] = b[i * n + j] + shift_b;
                    }
                }
                let ones = vec![1.0_f64; k];
                let Some(wy) = solve_linear_system(k, &a_sub, &ones, 1e-12) else {
                    continue;
                };
                let Some(wx) = solve_linear_system(k, &bt_sub, &ones, 1e-12) else {
                    continue;
                };
                let sy: f64 = wy.iter().sum();
                let sx: f64 = wx.iter().sum();
                if sy <= 0.0 || sx <= 0.0 {
                    continue;
                }
                if wy.iter().any(|&w| w <= tol) || wx.iter().any(|&w| w <= tol) {
                    continue;
                }
                let mut x = vec![0.0_f64; m];
                let mut y = vec![0.0_f64; n];
                for (&i, &w) in s1.iter().zip(wx.iter()) {
                    x[i] = w / sx;
                }
                for (&j, &w) in s2.iter().zip(wy.iter()) {
                    y[j] = w / sy;
                }
                let (u, v, max_dev_regret) = std_nash_verify_regret(a, b, m, n, &x, &y);
                if max_dev_regret <= 1e-7 {
                    eqs.push(StdNashEquilibrium {
                        s1: s1.clone(),
                        s2: s2.clone(),
                        x,
                        y,
                        u,
                        v,
                        max_dev_regret,
                    });
                }
            }
        }
    }
    eqs
}

/// Standard Lemke–Howson complementary-pivoting algorithm for `m × n` bimatrix games `(A, B)`.
/// Drops label `init_drop ∈ 0..(m + n)` and pivots between the two polyhedral tableaux.
pub fn std_nash_lemke_howson(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    init_drop: usize,
    tol: f64,
) -> Option<StdNashEquilibrium> {
    if m == 0 || n == 0 || init_drop >= m + n {
        return None;
    }
    let min_a = a.iter().copied().fold(f64::INFINITY, f64::min);
    let min_b = b.iter().copied().fold(f64::INFINITY, f64::min);
    let shift_a = if min_a <= 0.0 { 1.0 - min_a } else { 0.0 };
    let shift_b = if min_b <= 0.0 { 1.0 - min_b } else { 0.0 };

    let cols = m + n + 1;
    let mut tab1 = vec![0.0_f64; m * cols];
    for i in 0..m {
        tab1[i * cols + i] = 1.0;
        for j in 0..n {
            tab1[i * cols + (m + j)] = a[i * n + j] + shift_a;
        }
        tab1[i * cols + (m + n)] = 1.0;
    }
    let mut tab2 = vec![0.0_f64; n * cols];
    for j in 0..n {
        for i in 0..m {
            tab2[j * cols + i] = b[i * n + j] + shift_b;
        }
        tab2[j * cols + (m + j)] = 1.0;
        tab2[j * cols + (m + n)] = 1.0;
    }

    let mut basis1: Vec<usize> = (0..m).collect();
    let mut basis2: Vec<usize> = (m..(m + n)).collect();

    let pivot_tableau = |tab: &mut [f64], rows: usize, basis: &mut [usize], enter: usize| -> Option<usize> {
        let mut best_row = None;
        let mut best_ratio = f64::INFINITY;
        for r in 0..rows {
            let coeff = tab[r * cols + enter];
            if coeff > tol {
                let ratio = tab[r * cols + (m + n)] / coeff;
                if ratio < best_ratio - 1e-12 {
                    best_ratio = ratio;
                    best_row = Some(r);
                }
            }
        }
        let piv_r = best_row?;
        let piv_val = tab[piv_r * cols + enter];
        for c in 0..cols {
            tab[piv_r * cols + c] /= piv_val;
        }
        for r in 0..rows {
            if r == piv_r {
                continue;
            }
            let factor = tab[r * cols + enter];
            if factor.abs() > 0.0 {
                for c in 0..cols {
                    let pv = tab[piv_r * cols + c];
                    tab[r * cols + c] -= factor * pv;
                }
            }
        }
        let leaving = basis[piv_r];
        basis[piv_r] = enter;
        Some(leaving)
    };

    let mut entering = init_drop;
    let max_pivots = (m + n) * 50 + 20;
    for _ in 0..max_pivots {
        let leaving = if entering < m {
            pivot_tableau(&mut tab2, n, &mut basis2, entering)?
        } else {
            pivot_tableau(&mut tab1, m, &mut basis1, entering)?
        };
        if leaving == init_drop {
            break;
        }
        entering = leaving;
    }

    let mut x = vec![0.0_f64; m];
    for (r, &b_var) in basis2.iter().enumerate() {
        if b_var < m {
            x[b_var] = tab2[r * cols + (m + n)].max(0.0);
        }
    }
    let mut y = vec![0.0_f64; n];
    for (r, &b_var) in basis1.iter().enumerate() {
        if b_var >= m && b_var < m + n {
            y[b_var - m] = tab1[r * cols + (m + n)].max(0.0);
        }
    }
    let sx: f64 = x.iter().sum();
    let sy: f64 = y.iter().sum();
    if sx <= tol || sy <= tol {
        return None;
    }
    for xi in &mut x {
        *xi /= sx;
    }
    for yj in &mut y {
        *yj /= sy;
    }
    let s1: Vec<usize> = x
        .iter()
        .enumerate()
        .filter_map(|(i, &v)| if v > 1e-9 { Some(i) } else { None })
        .collect();
    let s2: Vec<usize> = y
        .iter()
        .enumerate()
        .filter_map(|(j, &v)| if v > 1e-9 { Some(j) } else { None })
        .collect();
    let (u, v, max_dev_regret) = std_nash_verify_regret(a, b, m, n, &x, &y);
    Some(StdNashEquilibrium {
        s1,
        s2,
        x,
        y,
        u,
        v,
        max_dev_regret,
    })
}

/// Standard discrete Fictitious Play (empirical best-response dynamics).
pub fn std_nash_fictitious_play(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    iters: usize,
) -> StdNashEquilibrium {
    let mut counts_x = vec![0.0_f64; m];
    let mut counts_y = vec![0.0_f64; n];
    counts_x[0] = 1.0;
    counts_y[0] = 1.0;

    for t in 1..=iters {
        let inv_t = 1.0 / (t as f64);
        let mut best_i = 0usize;
        let mut best_u = f64::NEG_INFINITY;
        for i in 0..m {
            let mut val = 0.0;
            for j in 0..n {
                val += a[i * n + j] * counts_y[j] * inv_t;
            }
            if val > best_u {
                best_u = val;
                best_i = i;
            }
        }
        let mut best_j = 0usize;
        let mut best_v = f64::NEG_INFINITY;
        for j in 0..n {
            let mut val = 0.0;
            for i in 0..m {
                val += b[i * n + j] * counts_x[i] * inv_t;
            }
            if val > best_v {
                best_v = val;
                best_j = j;
            }
        }
        counts_x[best_i] += 1.0;
        counts_y[best_j] += 1.0;
    }

    let sx: f64 = counts_x.iter().sum();
    let sy: f64 = counts_y.iter().sum();
    let x: Vec<f64> = counts_x.into_iter().map(|c| c / sx).collect();
    let y: Vec<f64> = counts_y.into_iter().map(|c| c / sy).collect();
    let s1: Vec<usize> = x
        .iter()
        .enumerate()
        .filter_map(|(i, &v)| if v > 1e-6 { Some(i) } else { None })
        .collect();
    let s2: Vec<usize> = y
        .iter()
        .enumerate()
        .filter_map(|(j, &v)| if v > 1e-6 { Some(j) } else { None })
        .collect();
    let (u, v, max_dev_regret) = std_nash_verify_regret(a, b, m, n, &x, &y);
    StdNashEquilibrium {
        s1,
        s2,
        x,
        y,
        u,
        v,
        max_dev_regret,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::grassmannian_nash;

    #[test]
    fn test_std_nash_canonical_games_and_cross_check() {
        // 1. Battle of the Sexes: 3 equilibria (2 pure, 1 mixed)
        let bos_a = [2.0, 0.0, 0.0, 1.0];
        let bos_b = [1.0, 0.0, 0.0, 2.0];
        let eqs_std = std_nash_support_enumeration(&bos_a, &bos_b, 2, 2, 1e-9);
        let eqs_grass = grassmannian_nash::gebr_dpp_multi_nash(&bos_a, &bos_b, 2, 2, 6, 350, 0.12, 0.06, 1e-3, 1e-8);
        assert_eq!(eqs_std.len(), 3);
        assert_eq!(eqs_grass.equilibria.len(), 3);
        for eq in &eqs_std {
            assert!(eq.max_dev_regret < 1e-12);
        }

        // Lemke-Howson finds valid equilibrium for every initial dropped label
        for drop in 0..4 {
            let lh = std_nash_lemke_howson(&bos_a, &bos_b, 2, 2, drop, 1e-12).unwrap();
            assert!(lh.max_dev_regret < 1e-12);
        }

        // 2. Rock-Paper-Scissors: unique totally mixed NE (1/3, 1/3, 1/3)
        let rps_a = [0.0, -1.0, 1.0, 1.0, 0.0, -1.0, -1.0, 1.0, 0.0];
        let rps_b = [0.0, 1.0, -1.0, -1.0, 0.0, 1.0, 1.0, -1.0, 0.0];
        let rps_std = std_nash_support_enumeration(&rps_a, &rps_b, 3, 3, 1e-9);
        assert_eq!(rps_std.len(), 1);
        for &p in &rps_std[0].x {
            assert!((p - 1.0 / 3.0).abs() < 1e-12);
        }
        let rps_lh = std_nash_lemke_howson(&rps_a, &rps_b, 3, 3, 0, 1e-12).unwrap();
        assert!(rps_lh.max_dev_regret < 1e-12);
        for &p in &rps_lh.x {
            assert!((p - 1.0 / 3.0).abs() < 1e-12);
        }

        // 3. Matching Pennies: Fictitious Play converges to (0.5, 0.5)
        let mp_a = [1.0, -1.0, -1.0, 1.0];
        let mp_b = [-1.0, 1.0, 1.0, -1.0];
        let fp = std_nash_fictitious_play(&mp_a, &mp_b, 2, 2, 5000);
        assert!(fp.max_dev_regret < 0.02);
        assert!((fp.x[0] - 0.5).abs() < 0.02);

        // 4. Prisoner's Dilemma: unique pure NE at (1, 1) with payoff (1, 1)
        let pd_a = [3.0, 0.0, 5.0, 1.0];
        let pd_b = [3.0, 5.0, 0.0, 1.0];
        let pd_std = std_nash_support_enumeration(&pd_a, &pd_b, 2, 2, 1e-9);
        assert_eq!(pd_std.len(), 1);
        assert_eq!(pd_std[0].s1, vec![1]);
        assert_eq!(pd_std[0].s2, vec![1]);
        assert!((pd_std[0].u - 1.0).abs() < 1e-12);
    }
}
