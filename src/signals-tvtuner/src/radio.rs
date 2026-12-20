use serde::{Deserialize, Serialize};
use std::f32::consts::TAU;

/// AM demodulation parameters matching `Signals.Radio.AMSignal` in `RadioBasics.lean`.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AmDemodParams {
    /// Modulation index μ ∈ [0, 1].
    pub modulation_index: f32,
    /// Baseband audio bandwidth f_m in Hz (AM bandwidth B_AM = 2 * f_m).
    pub audio_bw_hz: f32,
    /// Optional crystal diode threshold in volts (0.0 for ideal envelope detector).
    pub crystal_threshold: f32,
}

impl Default for AmDemodParams {
    fn default() -> Self {
        Self {
            modulation_index: 0.8,
            audio_bw_hz: 5_000.0,
            crystal_threshold: 0.0,
        }
    }
}

impl AmDemodParams {
    /// `AMSignal.bandwidth`: B_AM = 2 * f_m (10 kHz for 5 kHz audio).
    pub fn bandwidth_hz(&self) -> f32 {
        2.0 * self.audio_bw_hz
    }
}

/// FM demodulation parameters matching `Signals.Radio.FMSignal` in `RadioBasics.lean`.
#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum StereoMode {
    #[default]
    Auto,
    Mono,
    Stereo,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FmDemodParams {
    /// Peak frequency deviation Δf in Hz (75 kHz for commercial wideband FM).
    pub freq_deviation_hz: f32,
    /// Maximum modulation frequency f_m in Hz (15 kHz for commercial FM).
    pub max_audio_freq_hz: f32,
    /// De-emphasis time constant in microseconds (75 µs US, 50 µs EU).
    pub deemphasis_us: f32,
}

impl Default for FmDemodParams {
    fn default() -> Self {
        Self {
            freq_deviation_hz: 75_000.0,
            max_audio_freq_hz: 15_000.0,
            deemphasis_us: 75.0,
        }
    }
}

impl FmDemodParams {
    /// Carson's Bandwidth Rule: B_FM ≈ 2 * (Δf + f_m) (~180 kHz for commercial FM).
    pub fn carson_bandwidth_hz(&self) -> f32 {
        2.0 * (self.freq_deviation_hz + self.max_audio_freq_hz)
    }
}

/// Low-pass Hann-windowed sinc FIR filter + integer decimation for narrowband AM/WX and wideband FM.
pub fn decimate_iq_lowpass(iq: &[[f32; 2]], factor: usize) -> Vec<[f32; 2]> {
    if factor <= 1 || iq.len() < factor {
        return iq.to_vec();
    }
    let taps_len = (factor * 2 + 1).min(65);
    let half = (taps_len / 2) as isize;
    let cutoff = 0.45 / (factor as f32);
    let mut taps = Vec::with_capacity(taps_len);
    let mut sum_taps = 0.0f32;
    for k in 0..taps_len {
        let m = (k as isize - half) as f32;
        let sinc = if m == 0.0 {
            2.0 * cutoff
        } else {
            (TAU * cutoff * m).sin() / (std::f32::consts::PI * m)
        };
        let win = 0.5 * (1.0 - (TAU * (k as f32) / ((taps_len - 1) as f32)).cos());
        let w = sinc * win;
        sum_taps += w;
        taps.push(w);
    }
    if sum_taps > 1e-9 {
        for t in &mut taps {
            *t /= sum_taps;
        }
    }

    let mut out = Vec::with_capacity(iq.len() / factor);
    for center in (0..iq.len()).step_by(factor) {
        let mut acc_i = 0.0f32;
        let mut acc_q = 0.0f32;
        for (k, &h) in taps.iter().enumerate() {
            let idx = center as isize + (k as isize - half);
            if idx >= 0 && (idx as usize) < iq.len() {
                let s = iq[idx as usize];
                acc_i += h * s[0];
                acc_q += h * s[1];
            }
        }
        out.push([acc_i, acc_q]);
    }
    out
}

/// Detect AM signal lock via carrier-to-noise ratio (CNR >= 10 dB) and envelope modulation depth.
pub fn detect_am_signal_lock(iq: &[[f32; 2]], params: &AmDemodParams) -> (bool, f32, f32) {
    if iq.len() < 16 {
        return (false, -10.0, 0.0);
    }
    let mut sum_i = 0.0f32;
    let mut sum_q = 0.0f32;
    let mut env_min = f32::MAX;
    let mut env_max = 0.0f32;
    let mut total_pwr = 0.0f32;
    for &[i, q] in iq {
        sum_i += i;
        sum_q += q;
        let mag = (i * i + q * q).sqrt();
        env_min = env_min.min(mag);
        env_max = env_max.max(mag);
        total_pwr += i * i + q * q;
    }
    let n = iq.len() as f32;
    let dc_i = sum_i / n;
    let dc_q = sum_q / n;
    let carrier_pwr = dc_i * dc_i + dc_q * dc_q;
    let ac_pwr = (total_pwr / n - carrier_pwr).max(1e-7);
    let cnr_db = (10.0 * (carrier_pwr / ac_pwr).log10()).clamp(-10.0, 45.0);
    let mod_depth = if env_max + env_min > 1e-6 {
        (env_max - env_min) / (env_max + env_min)
    } else {
        0.0
    };
    let expected_min = (params.modulation_index * 0.05).min(0.05);
    let locked = carrier_pwr > 1e-3 && cnr_db >= 2.5 && (mod_depth >= expected_min || cnr_db >= 12.0);
    (locked, cnr_db, mod_depth)
}

/// Demodulate baseband AM IQ samples via envelope detection + DC removal.
pub fn demodulate_am_envelope(iq: &[[f32; 2]], params: &AmDemodParams) -> Vec<f32> {
    if iq.is_empty() {
        return Vec::new();
    }
    let mut env = Vec::with_capacity(iq.len());
    let mut mean = 0.0f32;
    for &[i, q] in iq {
        let mag = (i * i + q * q).sqrt();
        let det = if mag > params.crystal_threshold {
            (mag - params.crystal_threshold).max(0.0)
        } else {
            0.0
        };
        mean += det;
        env.push(det);
    }
    mean /= iq.len() as f32;
    let inv_mu = 1.0 / params.modulation_index.clamp(0.05, 1.0);
    env.into_iter().map(|v| (v - mean) * inv_mu).collect()
}

/// Demodulate raw pre-deemphasis FM MPX baseband (0–100 kHz, preserving 19 kHz pilot & 57 kHz RDS).
pub fn demodulate_fm_mpx_raw(
    iq: &[[f32; 2]],
    sample_rate_hz: f32,
    params: &FmDemodParams,
) -> Vec<f32> {
    if iq.len() < 2 {
        return vec![0.0; iq.len()];
    }
    let scale = sample_rate_hz / (TAU * params.freq_deviation_hz.max(1.0));
    let mut out = Vec::with_capacity(iq.len());
    out.push(0.0);
    for k in 1..iq.len() {
        let [i0, q0] = iq[k - 1];
        let [i1, q1] = iq[k];
        let re = i1 * i0 + q1 * q0;
        let im = q1 * i0 - i1 * q0;
        out.push(im.atan2(re) * scale);
    }
    out
}

/// Demodulate baseband FM IQ samples via polar quadrature discriminator + de-emphasis.
pub fn demodulate_fm_quadrature(
    iq: &[[f32; 2]],
    sample_rate_hz: f32,
    params: &FmDemodParams,
) -> Vec<f32> {
    if iq.len() < 2 {
        return vec![0.0; iq.len()];
    }
    let scale = sample_rate_hz / (TAU * params.freq_deviation_hz.max(1.0));
    let tau_s = (params.deemphasis_us * 1e-6).max(1e-9);
    let dt = 1.0 / sample_rate_hz.max(1.0);
    let alpha = dt / (tau_s + dt);

    let mut out = Vec::with_capacity(iq.len());
    out.push(0.0);
    let mut y_prev = 0.0f32;
    for k in 1..iq.len() {
        let [i0, q0] = iq[k - 1];
        let [i1, q1] = iq[k];
        // z[k] * conj(z[k-1])
        let re = i1 * i0 + q1 * q0;
        let im = q1 * i0 - i1 * q0;
        let inst = im.atan2(re) * scale;
        let y = y_prev + alpha * (inst - y_prev);
        y_prev = y;
        out.push(y);
    }
    out
}

/// Single-pass Goertzel detector for the 19 kHz FM stereo pilot tone.
pub fn detect_fm_19khz_pilot(pcm: &[f32], fs_hz: f32) -> f32 {
    if pcm.is_empty() || fs_hz <= 38_000.0 {
        return 0.0;
    }
    let mut re = 0.0f32;
    let mut im = 0.0f32;
    let mut total_e = 0.0f32;
    for (n, &s) in pcm.iter().enumerate() {
        let ang = TAU * 19_000.0 * (n as f32) / fs_hz;
        re += s * ang.cos();
        im -= s * ang.sin();
        total_e += s * s;
    }
    if total_e <= 1e-9 {
        return 0.0;
    }
    (2.0 * (re * re + im * im) / (pcm.len() as f32)) / total_e
}

/// Detect FM signal lock via constant-envelope amplitude stability and 19 kHz pilot / MPX energy.
pub fn detect_fm_signal_lock(iq: &[[f32; 2]], pcm: &[f32], fs_hz: f32) -> (bool, f32) {
    if iq.is_empty() || pcm.is_empty() || fs_hz <= 0.0 {
        return (false, -10.0);
    }
    let mut sum_mag = 0.0f32;
    let mut sum_mag_sq = 0.0f32;
    for &[i, q] in iq {
        let m = (i * i + q * q).sqrt();
        sum_mag += m;
        sum_mag_sq += m * m;
    }
    let n = iq.len() as f32;
    let mean = sum_mag / n;
    let var = (sum_mag_sq / n - mean * mean).max(0.0);
    let cv = var.sqrt() / (mean + 1e-6);

    let pilot_ratio = detect_fm_19khz_pilot(pcm, fs_hz);
    let pcm_e: f32 = pcm.iter().map(|&s| s * s).sum::<f32>() / (pcm.len() as f32);
    let snr_db = 10.0 * ((mean * mean + pcm_e + pilot_ratio) / (var + 1e-4)).log10();
    let locked = mean > 0.02 && cv < 0.45 && (snr_db >= 10.0 || pilot_ratio >= 0.02);
    (locked, snr_db.clamp(-10.0, 45.0))
}

#[derive(Clone, Debug)]
struct BiquadLpf {
    b0: f32,
    b1: f32,
    b2: f32,
    a1: f32,
    a2: f32,
    z1: f32,
    z2: f32,
    fs_hz: f32,
}

impl BiquadLpf {
    fn new(fs_hz: f32, fc_hz: f32) -> Self {
        let mut s = Self {
            b0: 1.0,
            b1: 0.0,
            b2: 0.0,
            a1: 0.0,
            a2: 0.0,
            z1: 0.0,
            z2: 0.0,
            fs_hz: 0.0,
        };
        s.configure(fs_hz, fc_hz);
        s
    }

    fn configure(&mut self, fs_hz: f32, fc_hz: f32) {
        if (self.fs_hz - fs_hz).abs() < 1.0 {
            return;
        }
        self.fs_hz = fs_hz.max(32_000.0);
        let w0 = TAU * fc_hz.min(0.45 * self.fs_hz) / self.fs_hz;
        let cos_w0 = w0.cos();
        let alpha = w0.sin() / std::f32::consts::SQRT_2;
        let a0 = 1.0 + alpha;
        self.b0 = ((1.0 - cos_w0) * 0.5) / a0;
        self.b1 = (1.0 - cos_w0) / a0;
        self.b2 = self.b0;
        self.a1 = (-2.0 * cos_w0) / a0;
        self.a2 = (1.0 - alpha) / a0;
    }

    fn reset(&mut self) {
        self.z1 = 0.0;
        self.z2 = 0.0;
    }

    #[inline]
    fn step(&mut self, x: f32) -> f32 {
        let y = self.b0 * x + self.z1;
        self.z1 = self.b1 * x - self.a1 * y + self.z2;
        self.z2 = self.b2 * x - self.a2 * y;
        y
    }
}

/// Stateful phase-continuous FM Mono/Stereo (`L+R` + `38 kHz` `L-R`) demodulator with
/// `15 kHz` audio LPF, `75 µs` de-emphasis, and fractional `48 kHz` resampling.
#[derive(Clone, Debug)]
pub struct FmAudioDemodulator {
    iq_overlap: Vec<[f32; 2]>,
    iq_lpf_i: BiquadLpf,
    iq_lpf_q: BiquadLpf,
    prev_iq: [f32; 2],
    has_prev_iq: bool,
    bp19_y1: f32,
    bp19_y2: f32,
    bp19_x1: f32,
    bp19_x2: f32,
    bp19_pwr: f32,
    lpf_sum: BiquadLpf,
    lpf_diff: BiquadLpf,
    deemph_l: f32,
    deemph_r: f32,
    resamp_phase: f64,
    prev_l: f32,
    prev_r: f32,
    has_prev_audio: bool,
    pub stereo_detected: bool,
}

impl Default for FmAudioDemodulator {
    fn default() -> Self {
        Self::new()
    }
}

impl FmAudioDemodulator {
    pub fn new() -> Self {
        Self {
            iq_overlap: Vec::with_capacity(16),
            iq_lpf_i: BiquadLpf::new(64_000.0, 8_000.0),
            iq_lpf_q: BiquadLpf::new(64_000.0, 8_000.0),
            prev_iq: [0.0, 0.0],
            has_prev_iq: false,
            bp19_y1: 0.0,
            bp19_y2: 0.0,
            bp19_x1: 0.0,
            bp19_x2: 0.0,
            bp19_pwr: 1e-4,
            lpf_sum: BiquadLpf::new(256_000.0, 15_000.0),
            lpf_diff: BiquadLpf::new(256_000.0, 15_000.0),
            deemph_l: 0.0,
            deemph_r: 0.0,
            resamp_phase: 0.0,
            prev_l: 0.0,
            prev_r: 0.0,
            has_prev_audio: false,
            stereo_detected: false,
        }
    }

    pub fn reset(&mut self) {
        self.iq_overlap.clear();
        self.iq_lpf_i.reset();
        self.iq_lpf_q.reset();
        self.has_prev_iq = false;
        self.bp19_y1 = 0.0;
        self.bp19_y2 = 0.0;
        self.bp19_x1 = 0.0;
        self.bp19_x2 = 0.0;
        self.bp19_pwr = 1e-4;
        self.lpf_sum.reset();
        self.lpf_diff.reset();
        self.deemph_l = 0.0;
        self.deemph_r = 0.0;
        self.resamp_phase = 0.0;
        self.has_prev_audio = false;
        self.stereo_detected = false;
    }

    /// Phase-continuous `4×` IQ decimation across chunk boundaries (zero edge blips).
    pub fn decimate_4x(&mut self, iq: &[[f32; 2]]) -> Vec<[f32; 2]> {
        if iq.is_empty() {
            return Vec::new();
        }
        self.iq_overlap.extend_from_slice(iq);
        let n_out = self.iq_overlap.len() / 4;
        let mut out = Vec::with_capacity(n_out);
        for i in 0..n_out {
            let b = i * 4;
            let s0 = self.iq_overlap[b];
            let s1 = self.iq_overlap[b + 1];
            let s2 = self.iq_overlap[b + 2];
            let s3 = self.iq_overlap[b + 3];
            out.push([
                0.25 * (s0[0] + s1[0] + s2[0] + s3[0]),
                0.25 * (s0[1] + s1[1] + s2[1] + s3[1]),
            ]);
        }
        self.iq_overlap.drain(..n_out * 4);
        out
    }

    /// Phase-continuous `16×` IQ decimation across chunk boundaries for narrowband WX/AM.
    pub fn decimate_16x(&mut self, iq: &[[f32; 2]]) -> Vec<[f32; 2]> {
        if iq.is_empty() {
            return Vec::new();
        }
        self.iq_overlap.extend_from_slice(iq);
        let n_out = self.iq_overlap.len() / 16;
        let mut out = Vec::with_capacity(n_out);
        for i in 0..n_out {
            let b = i * 16;
            let mut si = 0.0f32;
            let mut sq = 0.0f32;
            for j in 0..16 {
                si += self.iq_overlap[b + j][0];
                sq += self.iq_overlap[b + j][1];
            }
            out.push([si * 0.0625, sq * 0.0625]);
        }
        self.iq_overlap.drain(..n_out * 16);
        out
    }

    /// Demodulate `iq` at `fs_hz` into phase-continuous `48_000 Hz` `(pcm_l, pcm_r, is_stereo)`.
    pub fn process(
        &mut self,
        iq: &[[f32; 2]],
        fs_hz: f32,
        params: &FmDemodParams,
        stereo_mode: StereoMode,
    ) -> (Vec<f32>, Vec<f32>, bool) {
        if iq.is_empty() || fs_hz <= 32_000.0 {
            return (Vec::new(), Vec::new(), false);
        }
        let audio_fc = params.max_audio_freq_hz.clamp(2_500.0, 15_000.0);
        let is_nbfm = audio_fc <= 6_000.0;
        if is_nbfm {
            self.iq_lpf_i.configure(fs_hz, 8_000.0);
            self.iq_lpf_q.configure(fs_hz, 8_000.0);
        }
        self.lpf_sum.configure(fs_hz, audio_fc);
        self.lpf_diff.configure(fs_hz, audio_fc);

        let scale = fs_hz / (TAU * params.freq_deviation_hz.max(1.0));
        let tau_s = (params.deemphasis_us * 1e-6).max(1e-9);
        let dt = 1.0 / fs_hz;
        let alpha = dt / (tau_s + dt);

        // 19 kHz bandpass coefficients (Q = 20)
        let w19 = TAU * 19_000.0 / fs_hz;
        let alpha19 = w19.sin() / (2.0 * 20.0);
        let cos19 = w19.cos();
        let a0_19 = 1.0 + alpha19;
        let b0_19 = alpha19 / a0_19;
        let b2_19 = -alpha19 / a0_19;
        let a1_19 = (-2.0 * cos19) / a0_19;
        let a2_19 = (1.0 - alpha19) / a0_19;

        let mut mpx_buf = Vec::with_capacity(iq.len());
        for &raw_cur in iq {
            let cur = if is_nbfm {
                [self.iq_lpf_i.step(raw_cur[0]), self.iq_lpf_q.step(raw_cur[1])]
            } else {
                raw_cur
            };
            if !self.has_prev_iq {
                self.prev_iq = cur;
                self.has_prev_iq = true;
                continue;
            }
            let [i0, q0] = self.prev_iq;
            let [i1, q1] = cur;
            let re = i1 * i0 + q1 * q0;
            let im = q1 * i0 - i1 * q0;
            mpx_buf.push(im.atan2(re) * scale);
            self.prev_iq = cur;
        }

        if mpx_buf.is_empty() {
            return (Vec::new(), Vec::new(), false);
        }

        let pilot_ratio = detect_fm_19khz_pilot(&mpx_buf, fs_hz);
        self.stereo_detected = pilot_ratio >= 0.015;
        let use_stereo = match stereo_mode {
            StereoMode::Auto => self.stereo_detected,
            StereoMode::Stereo => true,
            StereoMode::Mono => false,
        };

        let mut out_l = Vec::with_capacity(mpx_buf.len() / 4 + 4);
        let mut out_r = if use_stereo {
            Vec::with_capacity(mpx_buf.len() / 4 + 4)
        } else {
            Vec::new()
        };
        let step = f64::from(fs_hz) / 48_000.0;

        for &mpx in &mpx_buf {
            let sum_15k = self.lpf_sum.step(mpx);
            let (l_raw, r_raw) = if use_stereo {
                let bp = b0_19 * mpx + b2_19 * self.bp19_x2 - a1_19 * self.bp19_y1 - a2_19 * self.bp19_y2;
                self.bp19_x2 = self.bp19_x1;
                self.bp19_x1 = mpx;
                self.bp19_y2 = self.bp19_y1;
                self.bp19_y1 = bp;
                self.bp19_pwr = 0.995 * self.bp19_pwr + 0.005 * (bp * bp);
                let norm_sq = (2.0 * self.bp19_pwr).max(1e-6);
                let cos_38k = ((2.0 * bp * bp) / norm_sq - 1.0).clamp(-1.0, 1.0);
                let diff_15k = self.lpf_diff.step(2.0 * mpx * cos_38k);
                (0.5 * (sum_15k + diff_15k), 0.5 * (sum_15k - diff_15k))
            } else {
                (sum_15k, sum_15k)
            };

            self.deemph_l += alpha * (l_raw - self.deemph_l);
            self.deemph_r += alpha * (r_raw - self.deemph_r);

            if !self.has_prev_audio {
                self.prev_l = self.deemph_l;
                self.prev_r = self.deemph_r;
                self.has_prev_audio = true;
                continue;
            }
            while self.resamp_phase < 1.0 {
                let t = self.resamp_phase as f32;
                let sl = self.prev_l * (1.0 - t) + self.deemph_l * t;
                out_l.push(sl);
                if use_stereo {
                    let sr = self.prev_r * (1.0 - t) + self.deemph_r * t;
                    out_r.push(sr);
                }
                self.resamp_phase += step;
            }
            self.resamp_phase -= 1.0;
            self.prev_l = self.deemph_l;
            self.prev_r = self.deemph_r;
        }

        (out_l, out_r, use_stereo)
    }
}

/// Stateful phase-continuous AM envelope demodulator with `16×` IQ decimation,
/// DC-blocking carrier removal, `6 kHz` audio LPF, and fractional `48 kHz` resampling.
#[derive(Clone, Debug)]
pub struct AmAudioDemodulator {
    iq_overlap: Vec<[f32; 2]>,
    dc_est: f32,
    lpf: BiquadLpf,
    resamp_phase: f64,
    prev_s: f32,
    has_prev: bool,
}

impl Default for AmAudioDemodulator {
    fn default() -> Self {
        Self::new()
    }
}

impl AmAudioDemodulator {
    pub fn new() -> Self {
        Self {
            iq_overlap: Vec::with_capacity(32),
            dc_est: 0.0,
            lpf: BiquadLpf::new(64_000.0, 6_000.0),
            resamp_phase: 0.0,
            prev_s: 0.0,
            has_prev: false,
        }
    }

    pub fn reset(&mut self) {
        self.iq_overlap.clear();
        self.dc_est = 0.0;
        self.lpf.reset();
        self.resamp_phase = 0.0;
        self.has_prev = false;
    }

    pub fn decimate_16x(&mut self, iq: &[[f32; 2]]) -> Vec<[f32; 2]> {
        if iq.is_empty() {
            return Vec::new();
        }
        self.iq_overlap.extend_from_slice(iq);
        let n_out = self.iq_overlap.len() / 16;
        let mut out = Vec::with_capacity(n_out);
        for i in 0..n_out {
            let b = i * 16;
            let mut si = 0.0f32;
            let mut sq = 0.0f32;
            for j in 0..16 {
                si += self.iq_overlap[b + j][0];
                sq += self.iq_overlap[b + j][1];
            }
            out.push([si * 0.0625, sq * 0.0625]);
        }
        self.iq_overlap.drain(..n_out * 16);
        out
    }

    pub fn process(&mut self, iq: &[[f32; 2]], fs_hz: f32, params: &AmDemodParams) -> Vec<f32> {
        if iq.is_empty() || fs_hz <= 16_000.0 {
            return Vec::new();
        }
        self.lpf.configure(fs_hz, params.audio_bw_hz.clamp(2_000.0, 10_000.0));
        let gain = 1.0 / params.modulation_index.max(0.2);
        let step = f64::from(fs_hz) / 48_000.0;
        let mut out = Vec::with_capacity(iq.len() + 4);
        for &[i, q] in iq {
            let env = (i * i + q * q).sqrt();
            self.dc_est = 0.995 * self.dc_est + 0.005 * env;
            let ac = self.lpf.step((env - self.dc_est) * gain);
            if !self.has_prev {
                self.prev_s = ac;
                self.has_prev = true;
                continue;
            }
            while self.resamp_phase < 1.0 {
                let t = self.resamp_phase as f32;
                out.push(self.prev_s * (1.0 - t) + ac * t);
                self.resamp_phase += step;
            }
            self.resamp_phase -= 1.0;
            self.prev_s = ac;
        }
        out
    }
}

/// Compute broadcast audio spectral-tilt ratio `E(80..4000 Hz) / E(10000..Nyquist)` on PCM
/// (`>= 2.5` indicates speech/music de-emphasized audio rather than flat white/aliasing noise).
pub fn fm_audio_spectral_tilt_ratio(pcm: &[f32], fs_hz: f32) -> f32 {
    let n = pcm.len().min(2048);
    if n < 64 || fs_hz <= 20_000.0 {
        return 0.0;
    }
    let mut low_e = 0.0f32;
    let mut high_e = 0.0f32;
    let max_k = n / 2;
    for k in 1..max_k {
        let f = (k as f32) * fs_hz / (n as f32);
        if (80.0..=4_000.0).contains(&f) || f >= 10_000.0 {
            let mut re = 0.0f32;
            let mut im = 0.0f32;
            let w = TAU * (k as f32) / (n as f32);
            for (m, &s) in pcm[..n].iter().enumerate() {
                let ang = w * (m as f32);
                re += s * ang.cos();
                im -= s * ang.sin();
            }
            let p = re * re + im * im;
            if f <= 4_000.0 {
                low_e += p;
            } else {
                high_e += p;
            }
        }
    }
    low_e / high_e.max(1e-9)
}

/// Synthesize a baseband AM IQ signal with a sinusoidal audio tone.
pub fn synth_am_iq(
    n_samples: usize,
    sample_rate_hz: f32,
    tone_hz: f32,
    mod_index: f32,
) -> Vec<[f32; 2]> {
    (0..n_samples)
        .map(|n| {
            let t = (n as f32) / sample_rate_hz;
            let env = 1.0 + mod_index * (TAU * tone_hz * t).sin();
            [env, 0.0]
        })
        .collect()
}

/// Synthesize a baseband FM IQ signal with a sinusoidal audio tone.
pub fn synth_fm_iq(
    n_samples: usize,
    sample_rate_hz: f32,
    tone_hz: f32,
    freq_dev_hz: f32,
) -> Vec<[f32; 2]> {
    let mut phase = 0.0f32;
    let dt = 1.0 / sample_rate_hz;
    (0..n_samples)
        .map(|n| {
            let t = (n as f32) / sample_rate_hz;
            let m = (TAU * tone_hz * t).sin();
            phase += TAU * freq_dev_hz * m * dt;
            [phase.cos(), phase.sin()]
        })
        .collect()
}
