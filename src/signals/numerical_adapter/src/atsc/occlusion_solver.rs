const C_MPS: f64 = 299_792_458.0;

#[derive(Copy, Clone, Debug)]
pub struct TransmitterNode {
    /// Local ENU coordinates (meters) relative to receiver origin
    pub pos_m: [f64; 3],
    /// RF carrier frequency in Hz (e.g., 503e6)
    pub carrier_hz: f64,
}

#[derive(Copy, Clone, Debug)]
pub struct BistaticObservation {
    pub tx_idx: usize,
    /// Measured excess bistatic delay (seconds)
    pub tau_s: f64,
    /// Measured bistatic Doppler shift (Hz)
    pub nu_hz: f64,
    /// Delay std-dev sqrt(s_tt) from NTGS splat (seconds)
    pub sigma_tau: f64,
    /// Doppler std-dev sqrt(s_nn) from NTGS splat (Hz)
    pub sigma_nu: f64,
    /// Optional azimuth bearing (radians, from 2-stick coherent AoA)
    pub aoa_rad: Option<f64>,
}

#[derive(Copy, Clone, Debug)]
pub struct OcclusionState {
    pub pos_m: [f64; 3],
    pub vel_mps: [f64; 3],
    pub residual_norm: f64,
    pub iterations: usize,
}

#[inline]
fn sub3(a: [f64; 3], b: [f64; 3]) -> [f64; 3] {
    [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
}

#[inline]
fn norm3(a: [f64; 3]) -> f64 {
    (a[0] * a[0] + a[1] * a[1] + a[2] * a[2]).sqrt()
}

#[inline]
fn dot3(a: [f64; 3], b: [f64; 3]) -> f64 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

/// Solve 6x6 linear system A * x = b via Gaussian elimination with partial pivoting.
fn solve_6x6(mut a: [[f64; 6]; 6], mut b: [f64; 6]) -> Option<[f64; 6]> {
    for col in 0..6 {
        let mut pivot = col;
        let mut max_val = a[col][col].abs();
        for row in (col + 1)..6 {
            if a[row][col].abs() > max_val {
                max_val = a[row][col].abs();
                pivot = row;
            }
        }
        if max_val < 1e-12 {
            return None;
        }
        a.swap(col, pivot);
        b.swap(col, pivot);

        let diag = a[col][col];
        for row in (col + 1)..6 {
            let factor = a[row][col] / diag;
            b[row] -= factor * b[col];
            for k in col..6 {
                a[row][k] -= factor * a[col][k];
            }
        }
    }

    let mut x = [0.0f64; 6];
    for row in (0..6).rev() {
        let mut sum = b[row];
        for k in (row + 1)..6 {
            sum -= a[row][k] * x[k];
        }
        x[row] = sum / a[row][row];
    }
    Some(x)
}

/// Estimate 3D occlusion position and velocity via Schubert-QFIM weighted Gauss-Newton.
pub fn solve_occlusion_3d(
    rx_pos_m: [f64; 3],
    transmitters: &[TransmitterNode],
    obs: &[BistaticObservation],
    init_pos_m: [f64; 3],
    init_vel_mps: [f64; 3],
    max_iters: usize,
) -> Option<OcclusionState> {
    let mut x = [
        init_pos_m[0], init_pos_m[1], init_pos_m[2],
        init_vel_mps[0], init_vel_mps[1], init_vel_mps[2],
    ];
    let mut lambda = 1e-3f64;
    let mut last_res = f64::INFINITY;

    for iter in 0..max_iters {
        let p = [x[0], x[1], x[2]];
        let v = [x[3], x[4], x[5]];

        let mut h = [[0.0f64; 6]; 6]; // Normal matrix J^T W J
        let mut g = [0.0f64; 6];      // Gradient J^T W r
        let mut cost = 0.0f64;

        let d_rx = sub3(p, rx_pos_m);
        let r_rx = norm3(d_rx).max(1e-3);
        let u_rx = [d_rx[0] / r_rx, d_rx[1] / r_rx, d_rx[2] / r_rx];

        for o in obs {
            let tx = &transmitters[o.tx_idx];
            let d_tx = sub3(p, tx.pos_m);
            let r_tx = norm3(d_tx).max(1e-3);
            let u_tx = [d_tx[0] / r_tx, d_tx[1] / r_tx, d_tx[2] / r_tx];
            let baseline = norm3(sub3(tx.pos_m, rx_pos_m));

            // 1. Bistatic range residual (meters): pred - meas
            let r_pred = (r_tx + r_rx) - baseline;
            let r_meas = C_MPS * o.tau_s;
            let res_r = r_pred - r_meas;
            let w_r = 4.0 / (C_MPS * o.sigma_tau.max(1e-9)).powi(2);

            let j_r = [
                u_tx[0] + u_rx[0],
                u_tx[1] + u_rx[1],
                u_tx[2] + u_rx[2],
                0.0, 0.0, 0.0,
            ];
            accumulate_normal(&mut h, &mut g, &j_r, res_r, w_r);
            cost += w_r * res_r * res_r;

            // 2. Bistatic Doppler residual (Hz): pred - meas
            let k_dop = -tx.carrier_hz / C_MPS;
            let u_sum = [u_tx[0] + u_rx[0], u_tx[1] + u_rx[1], u_tx[2] + u_rx[2]];
            let nu_pred = k_dop * dot3(u_sum, v);
            let res_nu = nu_pred - o.nu_hz;
            let w_nu = 4.0 / o.sigma_nu.max(1e-3).powi(2);

            // Analytical ∂ν/∂p (curvature term) + ∂ν/∂v
            let v_dot_utx = dot3(v, u_tx);
            let v_dot_urx = dot3(v, u_rx);
            let j_nu = [
                k_dop * ((v[0] - v_dot_utx * u_tx[0]) / r_tx + (v[0] - v_dot_urx * u_rx[0]) / r_rx),
                k_dop * ((v[1] - v_dot_utx * u_tx[1]) / r_tx + (v[1] - v_dot_urx * u_rx[1]) / r_rx),
                k_dop * ((v[2] - v_dot_utx * u_tx[2]) / r_tx + (v[2] - v_dot_urx * u_rx[2]) / r_rx),
                k_dop * u_sum[0],
                k_dop * u_sum[1],
                k_dop * u_sum[2],
            ];
            accumulate_normal(&mut h, &mut g, &j_nu, res_nu, w_nu);
            cost += w_nu * res_nu * res_nu;

            // 3. Optional 2-stick coherent AoA azimuth residual
            if let Some(aoa_meas) = o.aoa_rad {
                let rho2 = (d_rx[0] * d_rx[0] + d_rx[1] * d_rx[1]).max(1e-3);
                let aoa_pred = d_rx[1].atan2(d_rx[0]);
                let mut res_a = aoa_pred - aoa_meas;
                // Wrap angle residual to [-pi, pi]
                res_a = (res_a + std::f64::consts::PI).rem_euclid(std::f64::consts::TAU) - std::f64::consts::PI;
                let w_a = 4.0 / (0.02f64).powi(2); // ~1 deg bearing std-dev
                let j_a = [-d_rx[1] / rho2, d_rx[0] / rho2, 0.0, 0.0, 0.0, 0.0];
                accumulate_normal(&mut h, &mut g, &j_a, res_a, w_a);
                cost += w_a * res_a * res_a;
            }
        }

        // Levenberg-Marquardt damping on diagonal
        for i in 0..6 {
            h[i][i] += lambda * (h[i][i].max(1.0));
        }

        let neg_g = [-g[0], -g[1], -g[2], -g[3], -g[4], -g[5]];
        let step = solve_6x6(h, neg_g)?;
        let step_norm: f64 = step.iter().map(|s| s * s).sum::<f64>().sqrt();

        for i in 0..6 {
            x[i] += step[i];
        }
        last_res = cost.sqrt();

        if step_norm < 1e-4 {
            return Some(OcclusionState {
                pos_m: [x[0], x[1], x[2]],
                vel_mps: [x[3], x[4], x[5]],
                residual_norm: last_res,
                iterations: iter + 1,
            });
        }
        lambda = (lambda * 0.5).max(1e-6);
    }

    Some(OcclusionState {
        pos_m: [x[0], x[1], x[2]],
        vel_mps: [x[3], x[4], x[5]],
        residual_norm: last_res,
        iterations: max_iters,
    })
}

fn accumulate_normal(h: &mut [[f64; 6]; 6], g: &mut [f64; 6], j: &[f64; 6], res: f64, w: f64) {
    for r in 0..6 {
        let wjr = w * j[r];
        g[r] += wjr * res;
        for c in 0..6 {
            h[r][c] += wjr * j[c];
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_3tower_bistatic_3d_occlusion_recovery() {
        let rx = [0.0, 0.0, 10.0];
        let txs = [
            TransmitterNode { pos_m: [12_000.0, 2_000.0, 350.0], carrier_hz: 503e6 },
            TransmitterNode { pos_m: [-8_000.0, 11_000.0, 280.0], carrier_hz: 545e6 },
            TransmitterNode { pos_m: [3_000.0, -14_000.0, 400.0], carrier_hz: 587e6 },
        ];

        // True moving aircraft/occlusion at (1500m, 800m, 650m), velocity (-45, 25, -2) m/s
        let true_p = [1500.0, 800.0, 650.0];
        let true_v = [-45.0, 25.0, -2.0];

        let obs: Vec<BistaticObservation> = txs
            .iter()
            .enumerate()
            .map(|(i, tx)| {
                let d_tx = sub3(true_p, tx.pos_m);
                let d_rx = sub3(true_p, rx);
                let r_tx = norm3(d_tx);
                let r_rx = norm3(d_rx);
                let base = norm3(sub3(tx.pos_m, rx));
                let tau_s = (r_tx + r_rx - base) / C_MPS;
                let u_sum = [
                    d_tx[0] / r_tx + d_rx[0] / r_rx,
                    d_tx[1] / r_tx + d_rx[1] / r_rx,
                    d_tx[2] / r_tx + d_rx[2] / r_rx,
                ];
                let nu_hz = -(tx.carrier_hz / C_MPS) * dot3(u_sum, true_v);
                BistaticObservation {
                    tx_idx: i,
                    tau_s,
                    nu_hz,
                    sigma_tau: 5e-8,
                    sigma_nu: 0.5,
                    aoa_rad: None,
                }
            })
            .collect();

        let est = solve_occlusion_3d(rx, &txs, &obs, [1000.0, 500.0, 300.0], [0.0, 0.0, 0.0], 25)
            .expect("Solver should converge");

        let pos_err = norm3(sub3(est.pos_m, true_p));
        let vel_err = norm3(sub3(est.vel_mps, true_v));
        assert!(pos_err < 1.0, "Position error {pos_err:.3} m exceeds 1 m");
        assert!(vel_err < 0.2, "Velocity error {vel_err:.3} m/s exceeds 0.2 m/s");
    }
}
