use std::f32::consts::TAU;

#[inline]
fn cmul(a: [f32; 2], b: [f32; 2]) -> [f32; 2] {
    [a[0] * b[0] - a[1] * b[1], a[0] * b[1] + a[1] * b[0]]
}

#[inline]
fn cconj(a: [f32; 2]) -> [f32; 2] {
    [a[0], -a[1]]
}

/// In-place radix-2 Cooley-Tukey FFT (`buf.len()` must be a power of two).
pub fn fft_radix2(buf: &mut [[f32; 2]], inverse: bool) {
    let n = buf.len();
    if n <= 1 {
        return;
    }
    let mut j = 0usize;
    for i in 1..n {
        let mut bit = n >> 1;
        while j & bit != 0 {
            j ^= bit;
            bit >>= 1;
        }
        j ^= bit;
        if i < j {
            buf.swap(i, j);
        }
    }

    let sign = if inverse { 1.0f32 } else { -1.0f32 };
    let mut len = 2usize;
    while len <= n {
        let half = len >> 1;
        let ang = sign * TAU / (len as f32);
        let wlen = [ang.cos(), ang.sin()];
        for start in (0..n).step_by(len) {
            let mut w = [1.0f32, 0.0f32];
            for k in 0..half {
                let u = buf[start + k];
                let v = cmul(buf[start + k + half], w);
                buf[start + k] = [u[0] + v[0], u[1] + v[1]];
                buf[start + k + half] = [u[0] - v[0], u[1] - v[1]];
                w = cmul(w, wlen);
            }
        }
        len <<= 1;
    }

    if inverse {
        let inv_n = 1.0 / (n as f32);
        for x in buf.iter_mut() {
            x[0] *= inv_n;
            x[1] *= inv_n;
        }
    }
}

pub struct CoherentStitcher {
    n_in: usize,
    n_out: usize,
    phase_offset: f32,
    frac_delay: f32,
}

impl CoherentStitcher {
    pub fn new(n_in: usize, n_out: usize) -> Self {
        assert!(n_in.is_power_of_two() && n_out.is_power_of_two());
        Self {
            n_in,
            n_out,
            phase_offset: 0.0,
            frac_delay: 0.0,
        }
    }

    /// Align stick 1 to stick 0 using overlap bins, then fuse + apply Sato Hardy mask.
    pub fn stitch_frame(
        &mut self,
        stick0_iq: &mut [[f32; 2]],
        stick1_iq: &mut [[f32; 2]],
        out_analytic: &mut [[f32; 2]],
    ) {
        fft_radix2(stick0_iq, false);
        fft_radix2(stick1_iq, false);

        let overlap = 64usize.min(self.n_in / 2);
        let mut acc = [0.0f32; 2];
        let mut slope_acc = [0.0f32; 2];
        let mut prev = [1.0f32, 0.0f32];
        for m in 0..overlap {
            let b0 = stick0_iq[self.n_in / 2 - overlap + m];
            let b1 = stick1_iq[self.n_in / 2 + m];
            let cross = cmul(b0, cconj(b1));
            acc[0] += cross[0];
            acc[1] += cross[1];
            if m > 0 {
                let dc = cmul(cross, cconj(prev));
                slope_acc[0] += dc[0];
                slope_acc[1] += dc[1];
            }
            prev = cross;
        }
        self.phase_offset = acc[1].atan2(acc[0]);
        self.frac_delay = slope_acc[1].atan2(slope_acc[0]) * (self.n_out as f32) / TAU;

        out_analytic.fill([0.0, 0.0]);
        let half_in = self.n_in / 2;
        for k in 0..half_in {
            let s0 = stick0_iq[k];
            let ang = self.phase_offset + TAU * (k as f32) * self.frac_delay / (self.n_out as f32);
            let rot = [ang.cos(), ang.sin()];
            let s1 = cmul(stick1_iq[k], rot);

            out_analytic[k] = [s0[0] * 2.0, s0[1] * 2.0];
            out_analytic[half_in + k] = [s1[0] * 2.0, s1[1] * 2.0];
        }
        out_analytic[0][0] *= 0.5;
        out_analytic[0][1] *= 0.5;

        fft_radix2(out_analytic, true);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_coherent_stitcher_roundtrip() {
        let n_in = 256;
        let n_out = 512;
        let mut stitcher = CoherentStitcher::new(n_in, n_out);
        let mut s0 = vec![[1.0f32, 0.0f32]; n_in];
        let mut s1 = vec![[1.0f32, 0.0f32]; n_in];
        let mut out = vec![[0.0f32; 2]; n_out];
        stitcher.stitch_frame(&mut s0, &mut s1, &mut out);
        assert!(out.iter().all(|c| c[0].is_finite() && c[1].is_finite()));
    }
}
