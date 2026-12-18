use serde::{Deserialize, Serialize};

use crate::dvbt::{detect_ofdm_cyclic_prefix_lock, synth_dvbt_ofdm_iq};

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum IsdbTMode {
    Mode1, // 2K FFT
    Mode2, // 4K FFT
    Mode3, // 8K FFT
}

impl IsdbTMode {
    pub const fn n_fft(self) -> usize {
        match self {
            IsdbTMode::Mode1 => 2048,
            IsdbTMode::Mode2 => 4096,
            IsdbTMode::Mode3 => 8192,
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum IsdbTLayer {
    LayerA, // 1-seg mobile (QPSK)
    LayerB, // 12-seg HD (64-QAM)
    LayerC,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct IsdbTParams {
    pub tx_mode: IsdbTMode,
    pub guard_interval_denom: u16,
    pub one_seg_only: bool,
    pub active_layer: IsdbTLayer,
}

impl Default for IsdbTParams {
    fn default() -> Self {
        Self {
            tx_mode: IsdbTMode::Mode1,
            guard_interval_denom: 8,
            one_seg_only: false,
            active_layer: IsdbTLayer::LayerB,
        }
    }
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct IsdbTMetadata {
    pub tx_mode: String,
    pub segments_active: u8,
    pub active_layer: String,
    pub cp_correlation: f32,
    pub ofdm_snr_db: f32,
    pub locked: bool,
}

/// Japanese ISDB-T UHF channel frequency (Ch 13..=52, 6 MHz + 1/7 MHz offset).
pub fn isdbt_uhf_channel_freq_hz(uhf_channel: u16) -> u64 {
    if (13..=52).contains(&uhf_channel) {
        473_142_857 + u64::from(uhf_channel - 13) * 6_000_000
    } else {
        473_142_857
    }
}

pub fn synth_isdbt_iq(params: &IsdbTParams) -> Vec<[f32; 2]> {
    let n_fft = params.tx_mode.n_fft();
    let cp_len = (n_fft / usize::from(params.guard_interval_denom.max(4))).max(8);
    synth_dvbt_ofdm_iq(n_fft, cp_len)
}

pub fn decode_isdbt_frame(iq: &[[f32; 2]], params: &IsdbTParams) -> IsdbTMetadata {
    let n_fft = params.tx_mode.n_fft();
    let cp_len = (n_fft / usize::from(params.guard_interval_denom.max(4))).max(8);
    let (rho, _cfo) = detect_ofdm_cyclic_prefix_lock(iq, n_fft, cp_len, 8_126_984.0);
    let snr_db = if rho > 0.01 && rho < 0.999 {
        10.0 * (rho / (1.0 - rho)).log10()
    } else if rho >= 0.999 {
        30.0
    } else {
        -10.0
    };
    IsdbTMetadata {
        tx_mode: match params.tx_mode {
            IsdbTMode::Mode1 => "Mode 1 (2K)".into(),
            IsdbTMode::Mode2 => "Mode 2 (4K)".into(),
            IsdbTMode::Mode3 => "Mode 3 (8K)".into(),
        },
        segments_active: if params.one_seg_only { 1 } else { 13 },
        active_layer: match params.active_layer {
            IsdbTLayer::LayerA => "Layer A (1-seg)".into(),
            IsdbTLayer::LayerB => "Layer B (12-seg HD)".into(),
            IsdbTLayer::LayerC => "Layer C".into(),
        },
        cp_correlation: rho,
        ofdm_snr_db: snr_db,
        locked: rho >= 0.5,
    }
}
