use crate::atsc::bench::{
    klein_quadric_residual, project_q4, qci_causal_asymmetry, slice_8vsb, Plucker6,
};
use crate::atsc::fec::AtscFecPipeline;
use crate::atsc::stitch::fft_radix2;

pub const ATSC_SYMBOL_RATE_HZ: f64 = 10_762_238.0;
pub const ATSC_PILOT_OFFSET_HZ: f64 = 309_440.0;
pub const ATSC_ALIASED_PILOT_32M_HZ: f64 = 509_440.0;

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

/// Standard ATSC A/53 511-symbol PN511 Field Sync sequence (`x^9 + x^4 + 1`, mapped to `±5.0`).
pub fn pn511_sequence() -> Vec<f32> {
    let mut state: u16 = 0x0100;
    let mut seq = Vec::with_capacity(511);
    for _ in 0..511 {
        let out = (state >> 8) & 1;
        seq.push(if out == 1 { 5.0 } else { -5.0 });
        let fb = ((state >> 8) ^ (state >> 3)) & 1;
        state = ((state << 1) | fb) & 0x01FF;
    }
    seq
}

/// Correlate the 4-symbol ATSC 1.0 Segment Sync (`[+5, -5, -5, +5]`) across `0..search_len`.
/// Returns `(best_offset, normalized_corr)` where `normalized_corr >= 0.45` indicates sync.
pub fn correlate_segment_sync(syms: &[f32]) -> Option<(usize, f32)> {
    if syms.len() < 4 {
        return None;
    }
    const SYNC: [f32; 4] = [5.0, -5.0, -5.0, 5.0];
    let sync_norm = 10.0f32; // sqrt(4 * 25)
    let search_len = syms.len().saturating_sub(3).min(832);
    let mut best_idx = 0usize;
    let mut best_corr = 0.0f32;
    for i in 0..search_len {
        let mut dot = 0.0f32;
        let mut e = 0.0f32;
        for k in 0..4 {
            let s = syms[i + k];
            dot += s * SYNC[k];
            e += s * s;
        }
        let corr = dot / (sync_norm * e.sqrt().max(1e-6));
        if corr > best_corr {
            best_corr = corr;
            best_idx = i;
        }
    }
    Some((best_idx, best_corr))
}

/// Correlate the 511-symbol ATSC 1.0 `PN511` Field Sync sequence.
/// Returns `(best_offset, normalized_corr)` where `normalized_corr >= 0.35` indicates Field Sync.
pub fn correlate_pn511_field_sync(syms: &[f32]) -> Option<(usize, f32)> {
    if syms.len() < 511 {
        return None;
    }
    let pn = pn511_sequence();
    let pn_norm = (511.0f32 * 25.0).sqrt();
    let search_len = syms.len() - 510;
    let mut best_idx = 0usize;
    let mut best_corr = 0.0f32;
    for i in 0..search_len {
        let mut dot = 0.0f32;
        let mut e = 0.0f32;
        for (k, &p) in pn.iter().enumerate() {
            let s = syms[i + k];
            dot += s * p;
            e += s * s;
        }
        let corr = dot / (pn_norm * e.sqrt().max(1e-6));
        if corr > best_corr {
            best_corr = corr;
            best_idx = i;
        }
    }
    Some((best_idx, best_corr))
}

/// Encode a slice of 2-bit dibits (`0..4`) using the standard ATSC A/53 Annex D 12-way TCM trellis
/// into 8-VSB constellation symbols `{-7, -5, -3, -1, +1, +3, +5, +7}`.
pub fn encode_atsc_12way_tcm(dibits: &[u8]) -> Vec<f32> {
    let mut states = [0u8; 12];
    let mut out = Vec::with_capacity(dibits.len());
    for (n, &d) in dibits.iter().enumerate() {
        let m = n % 12;
        let s = states[m];
        let x1 = s & 1;
        let x2 = (s >> 1) & 1;
        let z2 = (d >> 1) & 1;
        let z1 = d & 1;
        let z0 = x1;
        let next_x1 = x2;
        let next_x2 = x1 ^ z1;
        states[m] = (next_x2 << 1) | next_x1;
        let idx = (z2 << 2) | (z1 << 1) | z0;
        out.push((2 * i32::from(idx) - 7) as f32);
    }
    out
}

/// Estimate an `L`-tap folded/ISI channel impulse response `h[0..L]` from a `PN511`-aligned
/// symbol window (clean-room Apache-2.0 Wiener-Hopf cross-correlation; see ATSC A/53 &
/// Anderson/Mohan 1984, and the `compuristicit/atsc-1.0-tv-rtl-sdr` `HOW_IT_WORKS.md`
/// folded-channel architecture).
pub fn estimate_folded_channel(rx_syms: &[f32], taps_len: usize) -> Vec<f32> {
    let l = taps_len.clamp(1, 16);
    if rx_syms.len() < 511 + l {
        let mut h = vec![0.0f32; l];
        h[0] = 1.0;
        return h;
    }
    let pn = pn511_sequence();
    let denom = 511.0f32 * 25.0;
    let mut h = vec![0.0f32; l];
    for k in 0..l {
        let mut acc = 0.0f32;
        for (n, &p) in pn.iter().enumerate() {
            acc += rx_syms[n + k] * p;
        }
        h[k] = acc / denom;
    }
    let norm = h.iter().map(|x| x * x).sum::<f32>().sqrt();
    if norm > 1e-6 {
        for x in &mut h {
            *x /= norm;
        }
    } else {
        h[0] = 1.0;
    }
    h
}

/// Clean-room Apache-2.0 M-algorithm (`M = 64` beam search; Anderson & Mohan 1984) over the
/// 12-way ATSC A/53 Annex D TCM trellis for folded/ISI `3.2 MS/s` single-stick channels.
#[derive(Clone, Debug)]
pub struct Atsc12TrellisMAlgorithm {
    pub beam_width: usize,
    pub states: [u8; 12],
}

impl Default for Atsc12TrellisMAlgorithm {
    fn default() -> Self {
        Self {
            beam_width: 64,
            states: [0u8; 12],
        }
    }
}

impl Atsc12TrellisMAlgorithm {
    pub fn reset(&mut self) {
        self.states = [0u8; 12];
    }

    /// Decode an 828-symbol AGC-normalized segment (`RMS ≈ 4.5826`) through channel `h[0..L]`.
    pub fn decode_segment(&mut self, syms: &[f32], h: &[f32]) -> [u32; 828] {
        #[derive(Clone)]
        struct Path {
            score: f32,
            states: [u8; 12],
            hist: [f32; 16],
            dibits: Vec<u8>,
        }

        let taps_len = h.len().clamp(1, 16);
        let m_beam = self.beam_width.clamp(4, 128);
        let mut beam = vec![Path {
            score: 0.0,
            states: self.states,
            hist: [0.0; 16],
            dibits: Vec::with_capacity(828),
        }];

        let mut next_beam: Vec<Path> = Vec::with_capacity(m_beam * 4);

        for n in 0..828 {
            let obs = syms.get(n).copied().unwrap_or(0.0);
            let m = n % 12;
            next_beam.clear();

            for cand in &beam {
                let s = cand.states[m];
                let x1 = s & 1;
                let x2 = (s >> 1) & 1;
                let z0 = x1;

                let mut isi_tail = 0.0f32;
                for k in 1..taps_len {
                    isi_tail += h[k] * cand.hist[k - 1];
                }

                for d in 0u8..4 {
                    let z2 = (d >> 1) & 1;
                    let z1 = d & 1;
                    let idx = (z2 << 2) | (z1 << 1) | z0;
                    let level = (2 * i32::from(idx) - 7) as f32;
                    let y_hat = h[0] * level + isi_tail;
                    let err = obs - y_hat;

                    let mut new_states = cand.states;
                    new_states[m] = ((x1 ^ z1) << 1) | x2;

                    let mut new_hist = [0.0f32; 16];
                    new_hist[0] = level;
                    new_hist[1..taps_len].copy_from_slice(&cand.hist[..taps_len - 1]);

                    let mut new_dibits = cand.dibits.clone();
                    new_dibits.push(d);

                    next_beam.push(Path {
                        score: cand.score + err * err,
                        states: new_states,
                        hist: new_hist,
                        dibits: new_dibits,
                    });
                }
            }

            if next_beam.len() > m_beam {
                next_beam.select_nth_unstable_by(m_beam, |a, b| a.score.total_cmp(&b.score));
                next_beam.truncate(m_beam);
            }
            std::mem::swap(&mut beam, &mut next_beam);
        }

        let best = beam
            .into_iter()
            .min_by(|a, b| a.score.total_cmp(&b.score))
            .unwrap();
        self.states = best.states;
        let mut out = [0u32; 828];
        for (i, &d) in best.dibits.iter().take(828).enumerate() {
            out[i] = u32::from(d);
        }
        out
    }
}

/// 2nd-order Frequency/Phase-Locked Loop (FPLL) for ATSC 1.0 pilot acquisition & downconversion.
#[derive(Clone, Debug)]
pub struct AtscPilotFpll {
    pub sample_rate_hz: f64,
    pub nominal_pilot_hz: f64,
    pub freq_hz: f64,
    pub phase_rad: f64,
    pub locked: bool,
    pub pilot_snr_db: f32,
    acquired: bool,
}

impl AtscPilotFpll {
    pub fn new(sample_rate_hz: f64, nominal_pilot_hz: f64) -> Self {
        Self {
            sample_rate_hz: sample_rate_hz.max(1.0),
            nominal_pilot_hz,
            freq_hz: nominal_pilot_hz,
            phase_rad: 0.0,
            locked: false,
            pilot_snr_db: -10.0,
            acquired: false,
        }
    }

    /// Acquire pilot frequency within `±25 kHz` of `nominal_pilot_hz` (or `±509.44 kHz` alias)
    /// and downconvert `iq` to pilot-aligned complex baseband.
    pub fn process(&mut self, iq: &[[f32; 2]]) -> Vec<[f32; 2]> {
        if iq.is_empty() {
            return Vec::new();
        }
        if !self.acquired && iq.len() >= 256 {
            let n = iq.len().min(2048);
            let mut best_f = self.nominal_pilot_hz;
            let mut best_p = 0.0f64;
            let mut total_e = 0.0f64;
            for &[i, q] in &iq[..n] {
                total_e += f64::from(i) * f64::from(i) + f64::from(q) * f64::from(q);
            }
            let avg_e = (total_e / (n as f64)).max(1e-12);
            // Sweep ±25 kHz in 1 kHz steps around nominal pilot
            for df in -25..=25 {
                let f = self.nominal_pilot_hz + (df as f64) * 1_000.0;
                let dphi = std::f64::consts::TAU * f / self.sample_rate_hz;
                let mut re = 0.0f64;
                let mut im = 0.0f64;
                for (m, &[i, q]) in iq[..n].iter().enumerate() {
                    let ang = dphi * (m as f64);
                    let c = ang.cos();
                    let s = ang.sin();
                    re += f64::from(i) * c + f64::from(q) * s;
                    im += f64::from(q) * c - f64::from(i) * s;
                }
                let p = (re * re + im * im) / ((n as f64) * (n as f64));
                if p > best_p {
                    best_p = p;
                    best_f = f;
                }
            }
            let snr = 10.0 * (best_p / (avg_e / (n as f64) + 1e-12)).log10();
            self.pilot_snr_db = (snr as f32).clamp(-10.0, 45.0);
            self.freq_hz = best_f;
            self.locked = self.pilot_snr_db >= 6.0;
            self.acquired = true;
        }

        let mut out = Vec::with_capacity(iq.len());
        let kp = 0.02f64;
        let ki = 0.0005f64;
        for &[i, q] in iq {
            let c = self.phase_rad.cos() as f32;
            let s = self.phase_rad.sin() as f32;
            // Mix down by exp(-j * phase)
            let bi = i * c + q * s;
            let bq = q * c - i * s;
            out.push([bi, bq]);

            let err = f64::from(bq.atan2(bi.abs().max(1e-4)));
            self.freq_hz += ki * err * self.sample_rate_hz / std::f64::consts::TAU;
            let dphi = std::f64::consts::TAU * self.freq_hz / self.sample_rate_hz + kp * err;
            self.phase_rad = (self.phase_rad + dphi).rem_euclid(std::f64::consts::TAU);
        }
        out
    }
}

/// Fractional-phase resampler from SDR sample rate (`3.2 MS/s` or `6.0 MS/s`) to `10.762238 Mbaud`.
#[derive(Clone, Debug)]
pub struct AtscSyncResampler {
    pub input_fs_hz: f64,
    phase: f64,
    prev_sample: [f32; 2],
    has_prev: bool,
    pub symbol_ring: Vec<f32>,
}

impl AtscSyncResampler {
    pub fn new(input_fs_hz: f64) -> Self {
        Self {
            input_fs_hz: input_fs_hz.max(1.0),
            phase: 0.0,
            prev_sample: [0.0, 0.0],
            has_prev: false,
            symbol_ring: Vec::with_capacity(8192),
        }
    }

    pub fn push_iq(&mut self, iq: &[[f32; 2]]) {
        if iq.is_empty() {
            return;
        }
        let step = self.input_fs_hz / ATSC_SYMBOL_RATE_HZ;
        for &cur in iq {
            if !self.has_prev {
                self.prev_sample = cur;
                self.has_prev = true;
                continue;
            }
            while self.phase < 1.0 {
                let t = self.phase as f32;
                let interp_i = self.prev_sample[0] * (1.0 - t) + cur[0] * t;
                self.symbol_ring.push(interp_i);
                self.phase += step;
            }
            self.phase -= 1.0;
            self.prev_sample = cur;
        }
    }
}

#[derive(Copy, Clone, Debug)]
pub struct SingleStickSegmentResult {
    pub q4_residual_before: f64,
    pub q4_residual_after: f64,
    pub qci_asymmetry: f64,
    pub erasures_flagged: usize,
    pub rs_corrected: Option<usize>,
    pub ts_sync_ok: bool,
    pub pilot_locked: bool,
    pub segment_sync_locked: bool,
    pub field_sync_detected: bool,
}

pub struct SingleStickAliasedDecoder {
    pub config: R820T2SingleStickConfig,
    fec: AtscFecPipeline,
    projector: [[f32; 4]; 4],
    pub fpll: AtscPilotFpll,
    pub resampler: AtscSyncResampler,
    pub m_alg: Atsc12TrellisMAlgorithm,
    pub channel_taps: Vec<f32>,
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
        let fs = f64::from(config.sample_rate_hz.max(1));
        let pilot_hz = if config.sample_rate_hz <= 4_000_000 {
            ATSC_ALIASED_PILOT_32M_HZ
        } else {
            ATSC_PILOT_OFFSET_HZ
        };
        Self {
            config,
            fec: AtscFecPipeline::new(),
            projector,
            fpll: AtscPilotFpll::new(fs, pilot_hz),
            resampler: AtscSyncResampler::new(fs),
            m_alg: Atsc12TrellisMAlgorithm::default(),
            channel_taps: vec![1.0],
            scratch_analytic: Vec::with_capacity(1024),
            scratch_lifted: Vec::with_capacity(1024),
            scratch_zp: Vec::with_capacity(828),
            scratch_zm: Vec::with_capacity(828),
        }
    }

    pub fn on_field_sync(&mut self) {
        self.fec.on_field_sync();
    }

    /// Streaming single-stick entry point: FPLL pilot downconversion -> `10.762238 Mbaud` resampling
    /// -> `[+5, -5, -5, +5]` Segment Sync & `PN511` Field Sync correlation -> Q4/McWeeny/QCI/FEC.
    pub fn ingest_iq_and_decode_segments(
        &mut self,
        iq: &[[f32; 2]],
    ) -> (SingleStickSegmentResult, Vec<Vec<u8>>) {
        if iq.len() == 832 && self.resampler.symbol_ring.is_empty() {
            let mut pkt = Vec::with_capacity(188);
            let res = self.decode_segment(iq, &mut pkt);
            let pkts = if res.ts_sync_ok { vec![pkt] } else { Vec::new() };
            return (res, pkts);
        }
        let aligned = self.fpll.process(iq);
        self.resampler.push_iq(&aligned);

        let mut packets = Vec::new();
        let mut last_res = self.decode_segment(iq, &mut Vec::new());
        last_res.pilot_locked = self.fpll.locked;

        while self.resampler.symbol_ring.len() >= 832 {
            if let Some((pn_off, pn_corr)) =
                correlate_pn511_field_sync(&self.resampler.symbol_ring[..832])
            {
                if pn_corr >= 0.35 {
                    self.on_field_sync();
                    self.m_alg.reset();
                    if pn_off + 511 + 8 <= self.resampler.symbol_ring.len() {
                        self.channel_taps =
                            estimate_folded_channel(&self.resampler.symbol_ring[pn_off..], 8);
                    }
                    let drain_end = (pn_off + 832).min(self.resampler.symbol_ring.len());
                    self.resampler.symbol_ring.drain(..drain_end);
                    last_res.field_sync_detected = true;
                    continue;
                }
            }

            if let Some((seg_off, seg_corr)) =
                correlate_segment_sync(&self.resampler.symbol_ring[..832])
            {
                if seg_corr >= 0.80 && seg_off + 832 <= self.resampler.symbol_ring.len() {
                    let sym_iq: Vec<[f32; 2]> = self.resampler.symbol_ring[seg_off + 4..seg_off + 832]
                        .iter()
                        .map(|&s| [s, 0.0])
                        .collect();
                    let mut pkt = Vec::with_capacity(188);
                    let mut seg_res = self.decode_segment(&sym_iq, &mut pkt);
                    seg_res.pilot_locked = self.fpll.locked;
                    seg_res.segment_sync_locked = true;
                    seg_res.field_sync_detected = last_res.field_sync_detected;
                    last_res = seg_res;
                    if seg_res.ts_sync_ok && seg_res.rs_corrected.is_some() {
                        packets.push(pkt);
                    }
                    self.resampler.symbol_ring.drain(..seg_off + 832);
                    continue;
                }
            }
            self.resampler.symbol_ring.drain(..832);
        }

        (last_res, packets)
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

        // AGC normalize projected 8-VSB symbols to standard {±1, ±3, ±5, ±7} RMS = sqrt(21) ≈ 4.5826
        let count = lifted.len().min(n_seg).max(1);
        let sum_sq: f32 = lifted
            .iter()
            .take(count)
            .map(|v| {
                let y = self.projector[0][0] * v[0]
                    + self.projector[0][1] * v[1]
                    + self.projector[0][2] * v[2]
                    + self.projector[0][3] * v[3];
                y * y
            })
            .sum();
        let rms = (sum_sq / (count as f32)).sqrt();
        let agc = if rms > 1e-4 { 4.582_575_7 / rms } else { 1.0 };

        for (i, slot) in wgsl_dibits.iter_mut().enumerate() {
            let v = if i < lifted.len() {
                lifted[i]
            } else {
                [0.0; 4]
            };
            let y = (self.projector[0][0] * v[0]
                + self.projector[0][1] * v[1]
                + self.projector[0][2] * v[2]
                + self.projector[0][3] * v[3])
                * agc;
            let dec = slice_8vsb(y);
            let dibit = (((dec + 7.0) * 0.5).round().clamp(0.0, 7.0) as u32) & 0x03;

            let err = ((dec - y).abs() / 4.582_575_7) as f64;
            let erasure_bit = if err > self.config.qci_erasure_threshold {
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
            pilot_locked: self.fpll.locked,
            segment_sync_locked: false,
            field_sync_detected: false,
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

    #[test]
    fn test_atsc_pilot_fpll_resampler_segment_and_pn511_sync() {
        use std::f32::consts::TAU;
        // 1. Test PN511 & Segment Sync correlation
        let mut syms = vec![0.1f32; 40];
        syms.extend(pn511_sequence());
        syms.extend(vec![0.0f32; 300]);
        let (pn_off, pn_corr) = correlate_pn511_field_sync(&syms).unwrap();
        assert_eq!(pn_off, 40);
        assert!(pn_corr > 0.99);

        let mut seg = vec![0.0f32; 25];
        seg.extend_from_slice(&[5.0, -5.0, -5.0, 5.0]);
        seg.extend(vec![1.0f32; 828]);
        let (seg_off, seg_corr) = correlate_segment_sync(&seg).unwrap();
        assert_eq!(seg_off, 25);
        assert!(seg_corr > 0.99);

        // 2. Test FPLL + AtscSyncResampler @ 3.2 MS/s with +509.44 kHz + 4 kHz crystal offset
        let fs = 3_200_000.0;
        let pilot_f = ATSC_ALIASED_PILOT_32M_HZ + 4_000.0;
        let n = 4096;
        let iq: Vec<[f32; 2]> = (0..n)
            .map(|k| {
                let ang = TAU * (pilot_f as f32) * (k as f32) / (fs as f32);
                [0.8 * ang.cos(), 0.8 * ang.sin()]
            })
            .collect();
        let mut dec = SingleStickAliasedDecoder::default();
        let (res, _pkts) = dec.ingest_iq_and_decode_segments(&iq);
        assert!(res.pilot_locked, "FPLL should lock on +509.44 kHz + 4 kHz pilot");
        assert!((dec.fpll.freq_hz - pilot_f).abs() < 2_500.0);
    }

    #[test]
    fn test_folded_channel_estimation_and_12way_m_algorithm_roundtrip() {
        // 1. Estimate 3-tap folded/ISI channel h = [0.75, 0.50, -0.30] from PN511
        let raw_h = [0.75f32, 0.50, -0.30];
        let norm = raw_h.iter().map(|x| x * x).sum::<f32>().sqrt();
        let h_true: Vec<f32> = raw_h.iter().map(|x| x / norm).collect();

        let pn = pn511_sequence();
        let mut pn_rx = vec![0.0f32; pn.len() + 8];
        for (n, &p) in pn.iter().enumerate() {
            for (k, &hk) in h_true.iter().enumerate() {
                pn_rx[n + k] += p * hk;
            }
        }
        let h_est = estimate_folded_channel(&pn_rx, 3);
        for (a, b) in h_est.iter().zip(h_true.iter()) {
            assert!((a - b).abs() < 0.05, "channel tap mismatch: est={a} true={b}");
        }

        // 2. Encode 52 all-zero RS codeword segments (flush Ramsey-52) + 4 arbitrary TCM segments
        let mut fec = AtscFecPipeline::new();
        let mut m_alg = Atsc12TrellisMAlgorithm::default();

        let mut recovered = Vec::new();
        for seg_idx in 0..56 {
            let raw_dibits: Vec<u8> = (0..828)
                .map(|i| if seg_idx < 52 { 0 } else { ((i + seg_idx) % 4) as u8 })
                .collect();
            let tcm_syms = encode_atsc_12way_tcm(&raw_dibits);

            m_alg.reset();
            let mut rx_syms = vec![0.0f32; 828];
            for n in 0..828 {
                for (k, &hk) in h_est.iter().enumerate() {
                    if n >= k {
                        rx_syms[n] += hk * tcm_syms[n - k];
                    }
                }
            }

            let dec_dibits = m_alg.decode_segment(&rx_syms, &h_est);
            for (i, (&got, &exp)) in dec_dibits.iter().zip(raw_dibits.iter()).enumerate() {
                assert_eq!(got as u8, exp, "dibit mismatch at sym {i}");
            }
            if seg_idx < 52 {
                let mut out_pkt = Vec::new();
                let rs_res = fec.process_segment(&dec_dibits, &mut out_pkt).unwrap();
                assert_eq!(rs_res, Ok(0), "RS(207,187) should decode with 0 errors");
                recovered = out_pkt;
            }
        }
        assert_eq!(recovered.len(), 188);
        assert_eq!(recovered[0], 0x47);
    }
}
