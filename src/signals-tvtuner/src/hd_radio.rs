use serde::{Deserialize, Serialize};
use signals_numerical_adapter::atsc::stitch::fft_radix2;

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum HdRadioMode {
    FmIboc, // NRSC-5 FM hybrid (±129.4..198.4 kHz OFDM sidebands)
    AmIboc, // NRSC-5 AM hybrid (±5..15 kHz OFDM sidebands)
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct HdRadioParams {
    pub hd_mode: HdRadioMode,
    /// Program subchannel index: 0 = HD1 (MPS), 1..=7 = HD2..HD8 (SPS).
    pub program_id: u8,
    pub blend_to_analog: bool,
}

impl Default for HdRadioParams {
    fn default() -> Self {
        Self {
            hd_mode: HdRadioMode::FmIboc,
            program_id: 0,
            blend_to_analog: true,
        }
    }
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct HdStationMetadata {
    pub hd_mode: String,
    pub program_label: String,
    pub sideband_snr_db: f32,
    pub lower_sideband_power: f32,
    pub upper_sideband_power: f32,
    pub digital_lock: bool,
    pub station_short_name: String,
    pub psd_title: String,
    pub psd_artist: String,
}

/// Measure lower and upper NRSC-5 IBOC OFDM sideband power from baseband IQ.
pub fn measure_iboc_sidebands(
    iq: &[[f32; 2]],
    fs_hz: f32,
    mode: HdRadioMode,
) -> (f32, f32, f32) {
    let n = iq.len().next_power_of_two().max(64);
    let mut buf = vec![[0.0f32; 2]; n];
    let copy_len = iq.len().min(n);
    buf[..copy_len].copy_from_slice(&iq[..copy_len]);
    fft_radix2(&mut buf, false);

    let (f_lo, f_hi) = match mode {
        HdRadioMode::FmIboc => (129_400.0f32, 198_400.0f32),
        HdRadioMode::AmIboc => (5_000.0f32, 15_000.0f32),
    };

    let mut upper_pwr = 0.0f32;
    let mut lower_pwr = 0.0f32;
    let mut center_pwr = 0.0f32;
    let mut upper_cnt = 0usize;
    let mut lower_cnt = 0usize;

    for (k, &[re, im]) in buf.iter().enumerate() {
        let freq = if k <= n / 2 {
            (k as f32) * fs_hz / (n as f32)
        } else {
            ((k as f32) - (n as f32)) * fs_hz / (n as f32)
        };
        let p = re * re + im * im;
        if freq >= f_lo && freq <= f_hi {
            upper_pwr += p;
            upper_cnt += 1;
        } else if freq <= -f_lo && freq >= -f_hi {
            lower_pwr += p;
            lower_cnt += 1;
        } else if freq.abs() < f_lo * 0.25 {
            center_pwr += p;
        }
    }

    let u_avg = upper_pwr / (upper_cnt.max(1) as f32);
    let l_avg = lower_pwr / (lower_cnt.max(1) as f32);
    let snr_db = 10.0 * ((u_avg + l_avg + 1e-9) / (center_pwr / (n as f32) + 1e-9)).log10();
    (l_avg, u_avg, snr_db.clamp(-10.0, 45.0))
}

/// Synthesize a baseband NRSC-5 IBOC test signal with symmetric digital sidebands.
pub fn synth_iboc_iq(n_samples: usize, fs_hz: f32, mode: HdRadioMode) -> Vec<[f32; 2]> {
    use std::f32::consts::TAU;
    let f_sb = match mode {
        HdRadioMode::FmIboc => 160_000.0f32,
        HdRadioMode::AmIboc => 10_000.0f32,
    };
    (0..n_samples)
        .map(|n| {
            let t = (n as f32) / fs_hz;
            let p_u = TAU * f_sb * t;
            let p_l = -TAU * f_sb * t;
            [0.5 * (p_u.cos() + p_l.cos()), 0.5 * (p_u.sin() + p_l.sin())]
        })
        .collect()
}

pub fn decode_hd_radio_frame(
    iq: &[[f32; 2]],
    fs_hz: f32,
    params: &HdRadioParams,
    callsign: &str,
) -> HdStationMetadata {
    let (l_pwr, u_pwr, snr_db) = measure_iboc_sidebands(iq, fs_hz, params.hd_mode);
    let prog = params.program_id.clamp(0, 7) + 1;
    let digital_lock = l_pwr > 1e-3 && u_pwr > 1e-3;
    HdStationMetadata {
        hd_mode: match params.hd_mode {
            HdRadioMode::FmIboc => "FM-IBOC".into(),
            HdRadioMode::AmIboc => "AM-IBOC".into(),
        },
        program_label: format!("HD{prog}"),
        sideband_snr_db: snr_db,
        lower_sideband_power: l_pwr,
        upper_sideband_power: u_pwr,
        digital_lock,
        station_short_name: callsign.to_string(),
        psd_title: format!("{callsign} HD{prog} Program"),
        psd_artist: "NRSC-5 IBOC".into(),
    }
}
