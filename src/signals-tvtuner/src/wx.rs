use serde::{Deserialize, Serialize};
use std::f32::consts::TAU;

use crate::radio::{demodulate_fm_quadrature, synth_fm_iq, FmDemodParams};

pub const WX_TONE_1050_HZ: f32 = 1_050.0;
pub const WX_SAME_MARK_HZ: f32 = 2_083.3333;
pub const WX_SAME_SPACE_HZ: f32 = 1_562.5;
pub const WX_SAME_BAUD: f32 = 520.8333;

/// Standard NOAA / Environment Canada VHF Weather Radio channel frequencies (WX1..=WX7).
pub fn wx_channel_freq_hz(wx_ch: u8) -> u64 {
    match wx_ch {
        1 => 162_550_000,
        2 => 162_400_000,
        3 => 162_475_000,
        4 => 162_425_000,
        5 => 162_450_000,
        6 => 162_500_000,
        7 => 162_525_000,
        _ => 162_550_000,
    }
}

/// Map a NOAA WX center frequency (within ±5 kHz) back to channel `1..=7`.
pub fn wx_channel_from_freq_hz(freq_hz: u64) -> Option<u8> {
    (1u8..=7).find(|&ch| wx_channel_freq_hz(ch).abs_diff(freq_hz) <= 5_000)
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WxParams {
    /// NOAA WX channel index `1..=7`.
    pub wx_channel: u8,
    /// Narrowband FM deviation in Hz (5 kHz standard).
    pub nbfm_deviation_hz: f32,
    /// Enable SAME (Specific Area Message Encoding) & 1050 Hz alert detection.
    pub same_alert_enabled: bool,
}

impl Default for WxParams {
    fn default() -> Self {
        Self {
            wx_channel: 1,
            nbfm_deviation_hz: 5_000.0,
            same_alert_enabled: true,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SameAlert {
    pub originator: String,
    pub event_code: String,
    pub fips_codes: Vec<String>,
    pub duration_hhmm: String,
    pub utc_jjjhhmm: String,
    pub callsign: String,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WxMetadata {
    pub wx_channel: u8,
    pub freq_hz: u64,
    pub alert_tone_1050hz: bool,
    pub same_alert: Option<SameAlert>,
    pub audio_rms: f32,
}

/// Parse a NOAA Weather Radio SAME header:
/// `ZCZC-ORG-EEE-PSSCCC+TTTT-JJJHHMM-LLLLLLLL-`
pub fn parse_same_header(msg: &str) -> Option<SameAlert> {
    let trimmed = msg.trim().trim_end_matches('-');
    let parts: Vec<&str> = trimmed.split('-').collect();
    if parts.len() < 6 || parts[0] != "ZCZC" {
        return None;
    }
    let originator = parts[1].to_string();
    let event_code = parts[2].to_string();
    let fips_and_dur = parts[3];
    let (fips_str, duration_hhmm) = fips_and_dur.split_once('+')?;
    let fips_codes = vec![fips_str.to_string()];
    let utc_jjjhhmm = parts[4].to_string();
    let callsign = parts[5].to_string();
    Some(SameAlert {
        originator,
        event_code,
        fips_codes,
        duration_hhmm: duration_hhmm.to_string(),
        utc_jjjhhmm,
        callsign,
    })
}

/// Detect the 1050 Hz NWS Warning Alarm Tone using a single-bin DFT (Goertzel) check.
pub fn detect_wx_1050hz_tone(pcm: &[f32], fs_hz: f32) -> bool {
    if pcm.len() < 32 || fs_hz <= 2_200.0 {
        return false;
    }
    let mut re = 0.0f32;
    let mut im = 0.0f32;
    let mut total_e = 0.0f32;
    for (n, &s) in pcm.iter().enumerate() {
        let ang = TAU * WX_TONE_1050_HZ * (n as f32) / fs_hz;
        re += s * ang.cos();
        im -= s * ang.sin();
        total_e += s * s;
    }
    if total_e <= 1e-9 {
        return false;
    }
    let tone_e = 2.0 * (re * re + im * im) / (pcm.len() as f32);
    (tone_e / total_e) >= 0.45
}

/// Detect NOAA WX NBFM signal lock via constant-envelope stability (`cv < 0.35`, `snr >= 10 dB`).
pub fn detect_wx_signal_lock(iq: &[[f32; 2]], pcm: &[f32]) -> (bool, f32) {
    if iq.is_empty() || pcm.is_empty() {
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
    let snr_db = (10.0 * ((mean * mean) / (var + 1e-6)).log10()).clamp(-10.0, 45.0);
    let locked = mean > 0.015 && cv < 0.35 && snr_db >= 10.0;
    (locked, snr_db)
}

/// Demodulate 520.83 bps AFSK SAME alert headers (`2083.3 Hz` mark = 1, `1562.5 Hz` space = 0).
pub fn demodulate_wx_same_afsk(pcm: &[f32], fs_hz: f32) -> Option<SameAlert> {
    if fs_hz < 8_000.0 {
        return None;
    }
    let spb = (fs_hz / WX_SAME_BAUD).round().max(4.0) as usize;
    if pcm.len() < spb * 24 {
        return None;
    }
    let mut bits = Vec::with_capacity(pcm.len() / spb);
    for chunk in pcm.chunks(spb) {
        if chunk.len() < spb {
            break;
        }
        let mut m_re = 0.0f32;
        let mut m_im = 0.0f32;
        let mut s_re = 0.0f32;
        let mut s_im = 0.0f32;
        for (k, &x) in chunk.iter().enumerate() {
            let t = (k as f32) / fs_hz;
            let am = TAU * WX_SAME_MARK_HZ * t;
            let asp = TAU * WX_SAME_SPACE_HZ * t;
            m_re += x * am.cos();
            m_im -= x * am.sin();
            s_re += x * asp.cos();
            s_im -= x * asp.sin();
        }
        let mark_e = m_re * m_re + m_im * m_im;
        let space_e = s_re * s_re + s_im * s_im;
        bits.push(if mark_e >= space_e { 1u8 } else { 0u8 });
    }
    // Search for `0xAB` LSB-first preamble (`1,1,0,1,0,1,0,1`) then decode ASCII bytes.
    for start in 0..bits.len().saturating_sub(32) {
        let mut byte0 = 0u8;
        for b in 0..8 {
            byte0 |= bits[start + b] << b;
        }
        if byte0 != 0xAB {
            continue;
        }
        let mut cursor = start;
        while cursor + 8 <= bits.len() {
            let mut v = 0u8;
            for b in 0..8 {
                v |= bits[cursor + b] << b;
            }
            if v == 0xAB {
                cursor += 8;
            } else {
                break;
            }
        }
        let mut ascii = String::new();
        while cursor + 8 <= bits.len() && ascii.len() < 128 {
            let mut ch = 0u8;
            for b in 0..8 {
                ch |= bits[cursor + b] << b;
            }
            cursor += 8;
            if (0x20..=0x7E).contains(&ch) {
                ascii.push(ch as char);
            } else {
                break;
            }
        }
        if let Some(alert) = parse_same_header(&ascii) {
            return Some(alert);
        }
    }
    None
}

/// Synthesize a NOAA WX NBFM IQ signal carrying a 520.83 bps AFSK SAME message (`0xAB` preamble + ASCII).
pub fn synth_wx_same_afsk_iq(same_msg: &str, fs_hz: f32, nbfm_dev_hz: f32) -> Vec<[f32; 2]> {
    let spb = (fs_hz / WX_SAME_BAUD).round().max(4.0) as usize;
    let mut bytes = vec![0xABu8; 8];
    bytes.extend_from_slice(same_msg.as_bytes());
    let mut audio = Vec::with_capacity(bytes.len() * 8 * spb);
    let mut afsk_phase = 0.0f32;
    let dt = 1.0 / fs_hz;
    for byte in bytes {
        for b in 0..8 {
            let bit = (byte >> b) & 1;
            let f_afsk = if bit == 1 {
                WX_SAME_MARK_HZ
            } else {
                WX_SAME_SPACE_HZ
            };
            for _ in 0..spb {
                afsk_phase += TAU * f_afsk * dt;
                audio.push(afsk_phase.sin());
            }
        }
    }
    let mut rf_phase = 0.0f32;
    audio
        .into_iter()
        .map(|m| {
            rf_phase += TAU * nbfm_dev_hz * m * dt;
            [rf_phase.cos(), rf_phase.sin()]
        })
        .collect()
}

pub fn synth_wx_iq(n_samples: usize, fs_hz: f32, params: &WxParams) -> Vec<[f32; 2]> {
    synth_fm_iq(n_samples, fs_hz, WX_TONE_1050_HZ, params.nbfm_deviation_hz)
}

pub fn decode_wx_frame(iq: &[[f32; 2]], fs_hz: f32, params: &WxParams, gain: f32) -> WxMetadata {
    let fm_params = FmDemodParams {
        freq_deviation_hz: params.nbfm_deviation_hz,
        max_audio_freq_hz: 3_000.0,
        deemphasis_us: 75.0,
    };
    let raw_pcm = demodulate_fm_quadrature(iq, fs_hz, &fm_params);
    let same_alert = if params.same_alert_enabled {
        demodulate_wx_same_afsk(&raw_pcm, fs_hz)
    } else {
        None
    };
    let mut sum_sq = 0.0f32;
    for &s in &raw_pcm {
        let g = s * gain;
        sum_sq += g * g;
    }
    let audio_rms = if raw_pcm.is_empty() {
        0.0
    } else {
        (sum_sq / (raw_pcm.len() as f32)).sqrt()
    };
    let alert_tone_1050hz = params.same_alert_enabled && detect_wx_1050hz_tone(&raw_pcm, fs_hz);
    WxMetadata {
        wx_channel: params.wx_channel,
        freq_hz: wx_channel_freq_hz(params.wx_channel),
        alert_tone_1050hz,
        same_alert,
        audio_rms,
    }
}
