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
    let locked = mean > 0.1 && cv < 0.35 && (snr_db >= 10.0 || pilot_ratio >= 0.02);
    (locked, snr_db.clamp(-10.0, 45.0))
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
