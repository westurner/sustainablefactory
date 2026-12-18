use crate::atsc::bench::{
    klein_quadric_residual, project_q4, qci_causal_asymmetry, slice_8vsb, Plucker6,
};
use crate::atsc::fec::AtscFecPipeline;
use crate::atsc::stitch::fft_radix2;

/// Hardware capture specification for Single-Stick Aliased Capture
/// (1 RTL-SDR v3/v4 at 3.2 MS/s with R820T2 analog IF filter widened to 6 MHz).
#[derive(Copy, Clone, Debug)]
pub struct R820T2SingleStickConfig {
    pub sample_rate_hz: u32,
    pub if_bandwidth_hz: u32,
    /// R820T2 IF filter register 0x0A override for wideband 6 MHz capture.
    pub if_bw_reg_0x0a: u8,
    /// R820T2 IF filter register 0x0B override for wideband 6 MHz capture.
    pub if_bw_reg_0x0b: u8,
    pub alias_lag_syms: usize,
    pub qci_erasure_threshold: f64,
    pub gshp_eta: f32,
}

impl Default for R820T2SingleStickConfig {
    fn default() -> Self {
        Self {
            sample_rate_hz: 3_200_000,
            if_bandwidth_hz: 6_000_000,
            if_bw_reg_0x0a: 0x0F,
            if_bw_reg_0x0b: 0x00,
            alias_lag_syms: 12,
            qci_erasure_threshold: 0.35,
            gshp_eta: 0.02,
        }
    }
}

/// Decode raw RTL-SDR unsigned 8-bit interleaved IQ (`.cu8`) into normalized `[-1.0, 1.0]` pairs.
pub fn decode_cu8_iq(raw: &[u8]) -> Vec<[f32; 2]> {
    raw.chunks_exact(2)
        .map(|pair| {
            [
                (f32::from(pair[0]) - 127.5) / 127.5,
                (f32::from(pair[1]) - 127.5) / 127.5,
            ]
        })
        .collect()
}

/// 2-fold spectral alias folding operator `A : ℂ^(2N) → ℂ^N`: `Y[k] = X[k] + X[k + N]`.
pub fn alias_fold_2x(spectrum: &[[f32; 2]]) -> Vec<[f32; 2]> {
    let n = spectrum.len() / 2;
    (0..n)
        .map(|k| {
            [
                spectrum[k][0] + spectrum[k + n][0],
                spectrum[k][1] + spectrum[k + n][1],
            ]
        })
        .collect()
}

/// Adjoint `A† : ℂ^N → ℂ^(2N)` of `alias_fold_2x` (spectral duplication).
pub fn alias_fold_2x_adjoint(folded: &[[f32; 2]]) -> Vec<[f32; 2]> {
    let n = folded.len();
    let mut out = vec![[0.0f32; 2]; 2 * n];
    for k in 0..n {
        out[k] = folded[k];
        out[k + n] = folded[k];
    }
    out
}

/// Compute the frequency-domain Sato `P_{H+}` analytic quadrature component `H{z}(t)` into `buf`.
pub fn hilbert_sato_hplus_into(iq: &[[f32; 2]], buf: &mut Vec<[f32; 2]>) {
    let n = iq.len().next_power_of_two().max(2);
    buf.clear();
    buf.resize(n, [0.0f32; 2]);
    buf[..iq.len()].copy_from_slice(iq);
    fft_radix2(buf, false);
    for (k, bin) in buf.iter_mut().enumerate() {
        if k == 0 || 2 * k == n {
            // keep 1x
        } else if 2 * k < n {
            bin[0] *= 2.0;
            bin[1] *= 2.0;
        } else {
            *bin = [0.0, 0.0];
        }
    }
    fft_radix2(buf, true);
    buf.truncate(iq.len());
}

/// Compute the frequency-domain Sato `P_{H+}` analytic quadrature component `H{z}(t)`.
pub fn hilbert_sato_hplus(iq: &[[f32; 2]]) -> Vec<[f32; 2]> {
    let mut buf = Vec::new();
    hilbert_sato_hplus_into(iq, &mut buf);
    buf
}

/// 4D Single-Stick Aliased Lift into preallocated `out` and `analytic` scratch buffers.
pub fn lift_single_stick_4d_into(
    iq: &[[f32; 2]],
    lag: usize,
    analytic: &mut Vec<[f32; 2]>,
    out: &mut Vec<[f32; 4]>,
) {
    hilbert_sato_hplus_into(iq, analytic);
    out.clear();
    out.reserve(iq.len());
    for t in 0..iq.len() {
        let z = iq[t];
        let h = analytic[t];
        let z_lag = if t >= lag { iq[t - lag] } else { [0.0, 0.0] };
        out.push([z[0], -z[1], h[1], z_lag[0]]);
    }
}

/// 4D Single-Stick Aliased Lift: `v(t) = [Re(z), Re(z*), Im(H{z}), Re(z(t - Δ))]`
/// capturing `[z(t), z*(t), H{z}(t), z(t - Δ)]` structure for `Gr_C(2,4)` unmixing.
pub fn lift_single_stick_4d(iq: &[[f32; 2]], lag: usize) -> Vec<[f32; 4]> {
    let mut analytic = Vec::new();
    let mut out = Vec::new();
    lift_single_stick_4d_into(iq, lag, &mut analytic, &mut out);
    out
}

#[derive(Copy, Clone, Debug)]
pub struct SingleStickSegmentResult {
    pub q4_residual_before: f64,
    pub q4_residual_after: f64,
    pub qci_asymmetry: f64,
    pub erasures_flagged: usize,
    pub rs_corrected: Option<usize>,
    pub ts_sync_ok: bool,
}

pub struct SingleStickAliasedDecoder {
    pub config: R820T2SingleStickConfig,
    fec: AtscFecPipeline,
    projector: [[f32; 4]; 4],
    scratch_analytic: Vec<[f32; 2]>,
    scratch_lifted: Vec<[f32; 4]>,
    scratch_zp: Vec<[f64; 2]>,
    scratch_zm: Vec<[f64; 2]>,
}

impl Default for SingleStickAliasedDecoder {
    fn default() -> Self {
        Self::new(R820T2SingleStickConfig::default())
    }
}

impl SingleStickAliasedDecoder {
    pub fn new(config: R820T2SingleStickConfig) -> Self {
        let mut projector = [[0.0f32; 4]; 4];
        projector[0][0] = 1.0;
        projector[1][1] = 1.0;
        Self {
            config,
            fec: AtscFecPipeline::new(),
            projector,
            scratch_analytic: Vec::with_capacity(1024),
            scratch_lifted: Vec::with_capacity(1024),
            scratch_zp: Vec::with_capacity(828),
            scratch_zm: Vec::with_capacity(828),
        }
    }

    pub fn on_field_sync(&mut self) {
        self.fec.on_field_sync();
    }

    /// Decode one 828-symbol+ segment from 3.2 MS/s aliased IQ into a 188-byte MPEG-2 TS packet.
    pub fn decode_segment(
        &mut self,
        iq: &[[f32; 2]],
        ts_out: &mut Vec<u8>,
    ) -> SingleStickSegmentResult {
        lift_single_stick_4d_into(
            iq,
            self.config.alias_lag_syms,
            &mut self.scratch_analytic,
            &mut self.scratch_lifted,
        );
        let lifted = &self.scratch_lifted;
        let n_seg = 828usize;

        let p = if lifted.len() >= 2 {
            Plucker6 {
                p12: [1.0, 0.0],
                p13: [lifted[0][0] as f64, lifted[0][1] as f64],
                p14: [lifted[1][0] as f64, lifted[1][1] as f64],
                p23: [lifted[0][2] as f64, lifted[0][3] as f64],
                p24: [lifted[1][2] as f64, lifted[1][3] as f64],
                p34: [0.8, 0.2],
            }
        } else {
            Plucker6::default()
        };
        let rb = klein_quadric_residual(p);
        let q4_residual_before = (rb[0] * rb[0] + rb[1] * rb[1]).sqrt();
        let q = project_q4(p);
        let ra = klein_quadric_residual(q);
        let q4_residual_after = (ra[0] * ra[0] + ra[1] * ra[1]).sqrt();

        self.scratch_zp.clear();
        self.scratch_zm.clear();
        for v in lifted.iter().take(n_seg) {
            self.scratch_zp.push([v[0] as f64, v[1] as f64]);
            self.scratch_zm.push([v[2] as f64, v[3] as f64]);
        }
        let qci_asymmetry = qci_causal_asymmetry(
            &self.scratch_zp,
            &self.scratch_zm,
            self.config.alias_lag_syms.max(1),
        );

        let mut wgsl_dibits = [0u32; 828];
        let mut erasures_flagged = 0usize;
        let eta = self.config.gshp_eta;

        for (i, slot) in wgsl_dibits.iter_mut().enumerate() {
            let v = if i < lifted.len() {
                lifted[i]
            } else {
                [0.0; 4]
            };
            let y = self.projector[0][0] * v[0]
                + self.projector[0][1] * v[1]
                + self.projector[0][2] * v[2]
                + self.projector[0][3] * v[3];
            let dec = slice_8vsb(y);
            let dibit = (((dec + 7.0) * 0.5).round().clamp(0.0, 7.0) as u32) & 0x03;

            let err = (dec - y).abs() as f64;
            let erasure_bit = if err > self.config.qci_erasure_threshold * 4.0 {
                erasures_flagged += 1;
                0x04u32
            } else {
                0u32
            };
            *slot = dibit | erasure_bit;

            if i % 12 == 0 {
                let n2 = v.iter().map(|x| x * x).sum::<f32>() + 1e-6;
                let inv_n = 1.0 / n2.sqrt();
                let u = [v[0] * inv_n, v[1] * inv_n, v[2] * inv_n, v[3] * inv_n];
                for r in 0..4 {
                    for c in 0..4 {
                        let outer = u[r] * u[c];
                        let pt = self.projector[r][c] + eta * (outer - self.projector[r][c]);
                        self.projector[r][c] = 3.0 * pt * pt - 2.0 * pt * pt * pt;
                    }
                }
            }
        }

        let rs_corrected = self
            .fec
            .process_segment(&wgsl_dibits, ts_out)
            .ok()
            .and_then(|r| r.ok());
        let ts_sync_ok = ts_out.len() == 188 && ts_out[0] == 0x47;

        SingleStickSegmentResult {
            q4_residual_before,
            q4_residual_after,
            qci_asymmetry,
            erasures_flagged,
            rs_corrected,
            ts_sync_ok,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_alias_fold_2x_bilinear_adjoint() {
        let x = [[1.0, 2.0], [-0.5, 0.3], [0.7, -1.2], [2.1, 0.4], [-1.0, 0.8], [0.2, 0.9]];
        let y = [[0.4, -0.6], [1.3, 0.2], [-0.9, 1.1]];
        let ax = alias_fold_2x(&x);
        let aty = alias_fold_2x_adjoint(&y);
        let lhs: f32 = ax.iter().zip(y.iter()).map(|(a, b)| a[0] * b[0] - a[1] * b[1]).sum();
        let rhs: f32 = x.iter().zip(aty.iter()).map(|(a, b)| a[0] * b[0] - a[1] * b[1]).sum();
        assert!((lhs - rhs).abs() < 1e-5);
    }

    #[test]
    fn test_single_stick_cu8_and_segment_decode() {
        let raw = vec![200u8; 832 * 2];
        let iq = decode_cu8_iq(&raw);
        assert_eq!(iq.len(), 832);
        let mut dec = SingleStickAliasedDecoder::default();
        dec.on_field_sync();
        let mut ts_out = Vec::new();
        let res = dec.decode_segment(&iq, &mut ts_out);
        assert!(res.ts_sync_ok);
        assert!(res.q4_residual_after < res.q4_residual_before);
    }
}
