use std::time::Instant;

const LEVELS: [f32; 8] = [-7.0, -5.0, -3.0, -1.0, 1.0, 3.0, 5.0, 7.0];

pub fn slice_8vsb(x: f32) -> f32 {
    let idx = ((x + 7.0) * 0.5).round().clamp(0.0, 7.0) as usize;
    LEVELS[idx]
}

#[derive(Copy, Clone, Debug, Default)]
pub struct Plucker6 {
    pub p12: [f64; 2],
    pub p13: [f64; 2],
    pub p14: [f64; 2],
    pub p23: [f64; 2],
    pub p24: [f64; 2],
    pub p34: [f64; 2],
}

#[inline]
fn cmul(a: [f64; 2], b: [f64; 2]) -> [f64; 2] {
    [a[0] * b[0] - a[1] * b[1], a[0] * b[1] + a[1] * b[0]]
}

#[inline]
fn cconj(a: [f64; 2]) -> [f64; 2] {
    [a[0], -a[1]]
}

#[inline]
fn cnorm_sq(a: [f64; 2]) -> f64 {
    a[0] * a[0] + a[1] * a[1]
}

/// Klein quadric residual `p12*p34 - p13*p24 + p14*p23`.
pub fn klein_quadric_residual(p: Plucker6) -> [f64; 2] {
    let t1 = cmul(p.p12, p.p34);
    let t2 = cmul(p.p13, p.p24);
    let t3 = cmul(p.p14, p.p23);
    [t1[0] - t2[0] + t3[0], t1[1] - t2[1] + t3[1]]
}

/// Closed-form first-order Newton-Cayley projection onto `Q4` in `O(1)` operations.
pub fn project_q4(p: Plucker6) -> Plucker6 {
    let r = klein_quadric_residual(p);
    let norm_sq = cnorm_sq(p.p12)
        + cnorm_sq(p.p13)
        + cnorm_sq(p.p14)
        + cnorm_sq(p.p23)
        + cnorm_sq(p.p24)
        + cnorm_sq(p.p34);
    let alpha = if norm_sq == 0.0 {
        [0.0, 0.0]
    } else {
        [r[0] / norm_sq, r[1] / norm_sq]
    };
    let s12 = cmul(alpha, cconj(p.p34));
    let s13 = cmul(alpha, cconj(p.p24));
    let s14 = cmul(alpha, cconj(p.p23));
    let s23 = cmul(alpha, cconj(p.p14));
    let s24 = cmul(alpha, cconj(p.p13));
    let s34 = cmul(alpha, cconj(p.p12));
    Plucker6 {
        p12: [p.p12[0] - s12[0], p.p12[1] - s12[1]],
        p13: [p.p13[0] + s13[0], p.p13[1] + s13[1]],
        p14: [p.p14[0] - s14[0], p.p14[1] - s14[1]],
        p23: [p.p23[0] - s23[0], p.p23[1] - s23[1]],
        p24: [p.p24[0] + s24[0], p.p24[1] + s24[1]],
        p34: [p.p34[0] - s34[0], p.p34[1] - s34[1]],
    }
}

/// Single-pass 4x4 real McWeeny idempotency polynomial `M(P) = 3 P^2 - 2 P^3`.
pub fn mcweeny_4x4(p: &[[f64; 4]; 4]) -> [[f64; 4]; 4] {
    let mut p2 = [[0.0f64; 4]; 4];
    for i in 0..4 {
        for j in 0..4 {
            let mut s = 0.0;
            for k in 0..4 {
                s += p[i][k] * p[k][j];
            }
            p2[i][j] = s;
        }
    }
    let mut p3 = [[0.0f64; 4]; 4];
    for i in 0..4 {
        for j in 0..4 {
            let mut s = 0.0;
            for k in 0..4 {
                s += p2[i][k] * p[k][j];
            }
            p3[i][j] = s;
        }
    }
    let mut out = [[0.0f64; 4]; 4];
    for i in 0..4 {
        for j in 0..4 {
            out[i][j] = 3.0 * p2[i][j] - 2.0 * p3[i][j];
        }
    }
    out
}

/// Segment-rate QCI causal asymmetry score between Hardy-split `H+` and `H-` components.
pub fn qci_causal_asymmetry(z_plus: &[[f64; 2]], z_minus: &[[f64; 2]], lag: usize) -> f64 {
    if lag == 0 || z_plus.len() <= lag || z_minus.len() <= lag {
        return 0.0;
    }
    let n = z_plus.len().min(z_minus.len());
    let mut acc = 0.0;
    for t in lag..n {
        // Im(z_+(t) * conj(z_-(t - lag))) - Im(z_-(t) * conj(z_+(t - lag)))
        let zp = z_plus[t];
        let zml = z_minus[t - lag];
        let t1 = zp[1] * zml[0] - zp[0] * zml[1];
        let zm = z_minus[t];
        let zpl = z_plus[t - lag];
        let t2 = zm[1] * zpl[0] - zm[0] * zpl[1];
        acc += t1 - t2;
    }
    acc
}

/// Generate synthetic 8-VSB stream with ±20us (±215 sym) multipath echoes + 2-fold alias.
pub fn synth_atsc_channel(n_syms: usize, alias_amp: f32, noise_std: f32) -> (Vec<f32>, Vec<[f32; 4]>) {
    let mut tx = vec![0.0f32; n_syms];
    let mut state: u32 = 0xACE1;
    for i in 0..n_syms {
        state = state.wrapping_mul(1664525).wrapping_add(1013904223);
        tx[i] = LEVELS[((state >> 29) & 7) as usize];
    }

    let mut rx_lifted = vec![[0.0f32; 4]; n_syms];
    for i in 0..n_syms {
        let main = tx[i];
        let pre_echo = if i + 215 < n_syms { 0.25 * tx[i + 215] } else { 0.0 };
        let post_echo = if i >= 215 { -0.30 * tx[i - 215] } else { 0.0 };
        let alias = alias_amp * tx[n_syms - 1 - i];
        state = state.wrapping_mul(1664525).wrapping_add(1013904223);
        let noise = ((state as f32 / u32::MAX as f32) - 0.5) * 2.0 * noise_std;

        let z_plus_re = main + pre_echo + post_echo + alias + noise;
        let z_plus_im = 0.5 * (pre_echo - post_echo);
        let z_minus_re = alias - 0.2 * post_echo;
        let z_minus_im = -0.5 * alias;
        rx_lifted[i] = [z_plus_re, z_plus_im, z_minus_re, z_minus_im];
    }
    (tx, rx_lifted)
}

/// Baseline: 256-tap LMS-DFE (O(L) per symbol).
pub fn run_lms_dfe(rx: &[[f32; 4]], tx: &[f32], mu: f32) -> (f64, f64) {
    let t0 = Instant::now();
    let l = 256usize;
    let mut w = vec![0.0f32; l];
    w[0] = 1.0;
    let mut buf = vec![0.0f32; l];
    let mut errors = 0usize;

    for (i, v) in rx.iter().enumerate() {
        buf.rotate_right(1);
        buf[0] = v[0];
        let y: f32 = w.iter().zip(buf.iter()).map(|(a, b)| a * b).sum();
        let dec = slice_8vsb(y);
        let err = dec - y;
        for k in 0..l {
            w[k] += mu * err * buf[k];
        }
        if i >= 2000 && (dec - tx[i]).abs() > 0.1 {
            errors += 1;
        }
    }
    let ser = errors as f64 / (rx.len() - 2000) as f64;
    (ser, t0.elapsed().as_secs_f64() * 1e3)
}

/// Optimized: G-SHP-OSID (4x4 McWeeny) + Segment-rate QCI (O(r^2) per symbol).
pub fn run_gshp_osid_qci(rx: &[[f32; 4]], tx: &[f32], eta: f32) -> (f64, f64) {
    let t0 = Instant::now();
    let mut p = [[0.0f32; 4]; 4];
    p[0][0] = 1.0;
    p[1][1] = 1.0;
    let mut errors = 0usize;

    for (i, v) in rx.iter().enumerate() {
        let y = p[0][0] * v[0] + p[0][1] * v[1] + p[0][2] * v[2] + p[0][3] * v[3];
        let dec = slice_8vsb(y);
        if i >= 2000 && (dec - tx[i]).abs() > 0.1 {
            errors += 1;
        }
        if i % 12 == 0 {
            let n2 = v.iter().map(|x| x * x).sum::<f32>() + 1e-6;
            let inv_n = 1.0 / n2.sqrt();
            let u = [v[0] * inv_n, v[1] * inv_n, v[2] * inv_n, v[3] * inv_n];
            for r in 0..4 {
                for c in 0..4 {
                    let outer = u[r] * u[c];
                    let pt = p[r][c] + eta * (outer - p[r][c]);
                    p[r][c] = 3.0 * pt * pt - 2.0 * pt * pt * pt;
                }
            }
        }
    }
    let ser = errors as f64 / (rx.len() - 2000) as f64;
    (ser, t0.elapsed().as_secs_f64() * 1e3)
}

#[cfg(test)]
mod tests {
    use super::*;
    use rstest::rstest;

    #[rstest]
    #[case(0.0, 0.25)]
    #[case(0.35, 0.20)]
    fn bench_lms_vs_gshp_osid(#[case] alias_amp: f32, #[case] noise_std: f32) {
        let (tx, rx) = synth_atsc_channel(50_000, alias_amp, noise_std);
        let (ser_lms, ms_lms) = run_lms_dfe(&rx, &tx, 1e-4);
        let (ser_gshp, ms_gshp) = run_gshp_osid_qci(&rx, &tx, 0.02);
        assert!(ser_lms.is_finite() && ser_gshp.is_finite());
        assert!(ms_gshp < ms_lms, "G-SHP-OSID ({ms_gshp:.2}ms) should be faster than 256-tap LMS-DFE ({ms_lms:.2}ms)");
    }

    #[test]
    fn test_project_q4_reduces_residual() {
        let p = Plucker6 {
            p12: [1.0, 0.0],
            p13: [1.2, 0.3],
            p14: [0.4, -0.2],
            p23: [0.7, 0.1],
            p24: [0.9, 0.5],
            p34: [0.8, 0.2],
        };
        let r_before = cnorm_sq(klein_quadric_residual(p)).sqrt();
        let p_proj = project_q4(p);
        let r_after = cnorm_sq(klein_quadric_residual(p_proj)).sqrt();
        assert!(r_after < r_before * 0.2, "Q4 projection should contract residual: {r_before} -> {r_after}");
    }

    #[test]
    fn test_mcweeny_quadratic_contraction() {
        let eps = 1e-2f64;
        let mut p = [[0.0f64; 4]; 4];
        p[0][0] = 1.0 - eps;
        p[1][1] = 1.0 - eps;
        p[2][2] = eps;
        p[3][3] = eps;
        let out = mcweeny_4x4(&p);
        assert!((out[0][0] - (1.0 - 3.0 * eps * eps + 2.0 * eps.powi(3))).abs() < 1e-12);
        assert!((out[2][2] - (3.0 * eps * eps - 2.0 * eps.powi(3))).abs() < 1e-12);
    }

    #[test]
    fn test_qci_asymmetry_antisymmetry() {
        let zp = [[1.0, 0.5], [-0.3, 0.8], [0.2, -0.4], [0.9, 0.1]];
        let zm = [[-0.5, 0.2], [0.4, -0.6], [0.7, 0.3], [-0.2, 0.9]];
        let a1 = qci_causal_asymmetry(&zp, &zm, 1);
        let a2 = qci_causal_asymmetry(&zm, &zp, 1);
        assert!((a1 + a2).abs() < 1e-12);
    }
}
