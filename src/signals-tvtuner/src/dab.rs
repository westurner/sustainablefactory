use serde::{Deserialize, Serialize};

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DabCodec {
    DabMp2,
    DabPlusHeAac,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DabMode {
    ModeI,
    ModeII,
    ModeIII,
    ModeIV,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DabParams {
    pub codec: DabCodec,
    pub tx_mode: DabMode,
    pub subchannel_id: u8,
    pub ensemble_block: String,
}

impl Default for DabParams {
    fn default() -> Self {
        Self {
            codec: DabCodec::DabPlusHeAac,
            tx_mode: DabMode::ModeI,
            subchannel_id: 0,
            ensemble_block: "12B".into(),
        }
    }
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DabMetadata {
    pub codec: String,
    pub ensemble_block: String,
    pub ensemble_label: String,
    pub service_label: String,
    pub subchannel_id: u8,
    pub null_symbol_idx: Option<usize>,
    pub dqpsk_dibits_decoded: usize,
    pub locked: bool,
}

/// Band III DAB/DAB+ ensemble block frequency lookup (`5A`..`13F`).
pub fn dab_band3_freq_hz(block: &str) -> u64 {
    match block.trim().to_ascii_uppercase().as_str() {
        "5A" => 174_928_000,
        "5B" => 176_640_000,
        "5C" => 178_352_000,
        "5D" => 180_064_000,
        "10B" => 211_648_000,
        "11D" => 222_064_000,
        "12A" => 223_936_000,
        "12B" => 225_648_000,
        "12C" => 227_360_000,
        "12D" => 229_072_000,
        _ => 225_648_000,
    }
}

/// Detect the DAB Null Symbol energy dip in a baseband IQ buffer.
pub fn detect_dab_null_symbol(iq: &[[f32; 2]], null_len: usize) -> Option<usize> {
    if iq.len() < null_len || null_len == 0 {
        return None;
    }
    let total_pwr: f32 = iq.iter().map(|[i, q]| i * i + q * q).sum();
    let avg_pwr = total_pwr / (iq.len() as f32);
    if avg_pwr <= 1e-9 {
        return None;
    }

    let mut win_pwr: f32 = iq[..null_len].iter().map(|[i, q]| i * i + q * q).sum();
    let mut best_idx = 0usize;
    let mut best_pwr = win_pwr;

    for idx in 1..=(iq.len() - null_len) {
        let [pi, pq] = iq[idx - 1];
        let [ni, nq] = iq[idx + null_len - 1];
        win_pwr += (ni * ni + nq * nq) - (pi * pi + pq * pq);
        if win_pwr < best_pwr {
            best_pwr = win_pwr;
            best_idx = idx;
        }
    }

    if (best_pwr / (null_len as f32)) < 0.2 * avg_pwr {
        Some(best_idx)
    } else {
        None
    }
}

/// Differential QPSK (DQPSK) demodulator across two consecutive DAB OFDM symbols.
pub fn demodulate_dqpsk_symbol(prev: &[[f32; 2]], curr: &[[f32; 2]]) -> Vec<u8> {
    prev.iter()
        .zip(curr.iter())
        .map(|(&[p_re, p_im], &[c_re, c_im])| {
            let re = c_re * p_re + c_im * p_im;
            let im = c_im * p_re - c_re * p_im;
            let b0 = if re < 0.0 { 1u8 } else { 0u8 };
            let b1 = if im < 0.0 { 1u8 } else { 0u8 };
            (b0 << 1) | b1
        })
        .collect()
}

/// Synthesize a DAB IQ frame containing a Null Symbol dip followed by PRS & DQPSK symbols.
pub fn synth_dab_frame_iq(null_len: usize, sym_len: usize) -> Vec<[f32; 2]> {
    use std::f32::consts::TAU;
    let mut out = Vec::with_capacity(null_len + 2 * sym_len + 64);
    out.extend(std::iter::repeat_n([0.8f32, 0.0f32], 32));
    out.extend(std::iter::repeat_n([0.0f32, 0.0f32], null_len));
    for k in 0..(2 * sym_len) {
        let ang = TAU * 7.0 * (k as f32) / (sym_len as f32);
        out.push([ang.cos(), ang.sin()]);
    }
    out
}

pub fn decode_dab_frame(iq: &[[f32; 2]], params: &DabParams, service_label: &str) -> DabMetadata {
    let null_len = 128.min(iq.len() / 4).max(16);
    let null_idx = detect_dab_null_symbol(iq, null_len);
    let start = null_idx.map_or(0, |idx| (idx + null_len).min(iq.len()));
    let sym_len = 128.min((iq.len() - start) / 2);
    let dibits = if sym_len >= 8 {
        demodulate_dqpsk_symbol(&iq[start..start + sym_len], &iq[start + sym_len..start + 2 * sym_len])
    } else {
        Vec::new()
    };

    DabMetadata {
        codec: match params.codec {
            DabCodec::DabMp2 => "DAB (MP2)".into(),
            DabCodec::DabPlusHeAac => "DAB+ (HE-AACv2 + RS)".into(),
        },
        ensemble_block: params.ensemble_block.clone(),
        ensemble_label: format!("SFAC-DAB-{}", params.ensemble_block),
        service_label: service_label.to_string(),
        subchannel_id: params.subchannel_id,
        null_symbol_idx: null_idx,
        dqpsk_dibits_decoded: dibits.len(),
        locked: null_idx.is_some() && !dibits.is_empty(),
    }
}
