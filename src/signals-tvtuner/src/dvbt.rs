use serde::{Deserialize, Serialize};

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DvbStandard {
    DvbT,
    DvbT2,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DvbFftSize {
    Fft2k,
    Fft4k,
    Fft8k,
    Fft16k,
    Fft32k,
}

impl DvbFftSize {
    pub const fn n_fft(self) -> usize {
        match self {
            DvbFftSize::Fft2k => 2048,
            DvbFftSize::Fft4k => 4096,
            DvbFftSize::Fft8k => 8192,
            DvbFftSize::Fft16k => 16384,
            DvbFftSize::Fft32k => 32768,
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DvbParams {
    pub standard: DvbStandard,
    pub fft_size: DvbFftSize,
    pub guard_interval_denom: u16,
    pub bandwidth_hz: u32,
    pub plp_id: u8,
}

impl Default for DvbParams {
    fn default() -> Self {
        Self {
            standard: DvbStandard::DvbT2,
            fft_size: DvbFftSize::Fft8k,
            guard_interval_denom: 8,
            bandwidth_hz: 8_000_000,
            plp_id: 0,
        }
    }
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DvbMetadata {
    pub standard: String,
    pub fft_size: usize,
    pub plp_id: u8,
    pub cp_correlation: f32,
    pub cfo_hz: f32,
    pub ofdm_snr_db: f32,
    pub locked: bool,
}

/// European / ITU-R UHF DVB-T/T2 channel center frequency (Ch 21..=69, 8 MHz spacing).
pub fn dvbt_uhf_channel_freq_hz(uhf_channel: u16) -> u64 {
    if (21..=69).contains(&uhf_channel) {
        474_000_000 + u64::from(uhf_channel - 21) * 8_000_000
    } else {
        474_000_000
    }
}

/// Cyclic-prefix autocorrelation detector for DVB-T/T2 OFDM symbol lock and fractional CFO.
pub fn detect_ofdm_cyclic_prefix_lock(
    iq: &[[f32; 2]],
    n_fft: usize,
    cp_len: usize,
    fs_hz: f32,
) -> (f32, f32) {
    if iq.len() < n_fft + cp_len || cp_len == 0 || n_fft == 0 {
        return (0.0, 0.0);
    }
    let mut corr_re = 0.0f32;
    let mut corr_im = 0.0f32;
    let mut pwr = 0.0f32;
    for k in 0..cp_len {
        let [a_re, a_im] = iq[k];
        let [b_re, b_im] = iq[k + n_fft];
        corr_re += a_re * b_re + a_im * b_im;
        corr_im += a_im * b_re - a_re * b_im;
        pwr += 0.5 * (a_re * a_re + a_im * a_im + b_re * b_re + b_im * b_im);
    }
    let rho = (corr_re * corr_re + corr_im * corr_im).sqrt() / (pwr + 1e-9);
    let cfo_hz = corr_im.atan2(corr_re) * fs_hz / (std::f32::consts::TAU * (n_fft as f32));
    (rho.clamp(0.0, 1.0), cfo_hz)
}

/// Synthesize a valid cyclic-prefix OFDM symbol for DVB-T/T2 testing.
pub fn synth_dvbt_ofdm_iq(n_fft: usize, cp_len: usize) -> Vec<[f32; 2]> {
    use std::f32::consts::TAU;
    let mut body = Vec::with_capacity(n_fft);
    for k in 0..n_fft {
        let ang = TAU * 17.0 * (k as f32) / (n_fft as f32);
        body.push([ang.cos(), ang.sin()]);
    }
    let mut out = Vec::with_capacity(cp_len + n_fft);
    out.extend_from_slice(&body[n_fft - cp_len..]);
    out.extend_from_slice(&body);
    out
}

pub fn decode_dvbt_frame(iq: &[[f32; 2]], fs_hz: f32, params: &DvbParams) -> DvbMetadata {
    let n_fft = params.fft_size.n_fft();
    let cp_len = (n_fft / usize::from(params.guard_interval_denom.max(4))).max(8);
    let (rho, cfo_hz) = detect_ofdm_cyclic_prefix_lock(iq, n_fft, cp_len, fs_hz);
    let snr_db = if rho > 0.01 && rho < 0.999 {
        10.0 * (rho / (1.0 - rho)).log10()
    } else if rho >= 0.999 {
        30.0
    } else {
        -10.0
    };
    DvbMetadata {
        standard: match params.standard {
            DvbStandard::DvbT => "DVB-T".into(),
            DvbStandard::DvbT2 => "DVB-T2".into(),
        },
        fft_size: params.fft_size.n_fft(),
        plp_id: params.plp_id,
        cp_correlation: rho,
        cfo_hz,
        ofdm_snr_db: snr_db,
        locked: rho >= 0.5,
    }
}
