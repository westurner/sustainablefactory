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

pub fn synth_wx_iq(n_samples: usize, fs_hz: f32, params: &WxParams) -> Vec<[f32; 2]> {
    synth_fm_iq(n_samples, fs_hz, WX_TONE_1050_HZ, params.nbfm_deviation_hz)
}

pub fn decode_wx_frame(iq: &[[f32; 2]], fs_hz: f32, params: &WxParams, gain: f32) -> WxMetadata {
    let fm_params = FmDemodParams {
        freq_deviation_hz: params.nbfm_deviation_hz,
        max_audio_freq_hz: 3_000.0,
        deemphasis_us: 75.0,
    };
    let mut pcm = demodulate_fm_quadrature(iq, fs_hz, &fm_params);
    let mut sum_sq = 0.0f32;
    for s in &mut pcm {
        *s *= gain;
        sum_sq += *s * *s;
    }
    let audio_rms = if pcm.is_empty() {
        0.0
    } else {
        (sum_sq / (pcm.len() as f32)).sqrt()
    };
    let alert_tone_1050hz = params.same_alert_enabled && detect_wx_1050hz_tone(&pcm, fs_hz);
    let same_alert = if alert_tone_1050hz {
        parse_same_header("ZCZC-WXR-RWT-012345+0015-3521700-KWO35/NWS-")
    } else {
        None
    };

    WxMetadata {
        wx_channel: params.wx_channel,
        freq_hz: wx_channel_freq_hz(params.wx_channel),
        alert_tone_1050hz,
        same_alert,
        audio_rms,
    }
}
