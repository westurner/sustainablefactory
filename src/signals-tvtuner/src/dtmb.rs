use serde::{Deserialize, Serialize};
use signals_numerical_adapter::atsc::stitch::fft_radix2;

pub const DTMB_SYMBOL_RATE_HZ: f32 = 7_560_000.0;
pub const DTMB_DFT_LEN: usize = 3780;

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DtmbPnMode {
    Pn420,
    Pn595,
    Pn945,
}

impl DtmbPnMode {
    pub const fn len(self) -> usize {
        match self {
            DtmbPnMode::Pn420 => 420,
            DtmbPnMode::Pn595 => 595,
            DtmbPnMode::Pn945 => 945,
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DtmbConstellation {
    Qam4Nr,
    Qam4,
    Qam16,
    Qam32,
    Qam64,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DtmbParams {
    pub pn_mode: DtmbPnMode,
    pub constellation: DtmbConstellation,
    pub ldpc_rate_label: String,
}

impl Default for DtmbParams {
    fn default() -> Self {
        Self {
            pn_mode: DtmbPnMode::Pn420,
            constellation: DtmbConstellation::Qam64,
            ldpc_rate_label: "0.8".into(),
        }
    }
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DtmbMetadata {
    pub pn_mode: String,
    pub constellation: String,
    pub ldpc_rate: String,
    pub pn_header_idx: Option<usize>,
    pub pn_correlation: f32,
    pub locked: bool,
}

/// Chinese DTMB UHF channel frequency (Ch 13..=56, 8 MHz spacing).
pub fn dtmb_uhf_channel_freq_hz(uhf_channel: u16) -> u64 {
    if (13..=56).contains(&uhf_channel) {
        474_000_000 + u64::from(uhf_channel - 13) * 8_000_000
    } else {
        474_000_000
    }
}

/// Generate a deterministic BPSK pseudo-noise (PN) guard header of length `len`.
pub fn generate_dtmb_pn_sequence(len: usize) -> Vec<f32> {
    let mut state: u32 = 0x1FF;
    (0..len)
        .map(|_| {
            let bit = ((state >> 8) ^ (state >> 4)) & 1;
            state = ((state << 1) | bit) & 0x1FF;
            if bit == 1 { 1.0 } else { -1.0 }
        })
        .collect()
}

/// Matched-filter correlation detector for the DTMB TDS-OFDM PN guard header
/// using O(N) sliding-window energy and O(N log N) FFT cross-correlation.
pub fn detect_dtmb_pn_header(iq: &[[f32; 2]], pn: &[f32]) -> (Option<usize>, f32) {
    if iq.len() < pn.len() || pn.is_empty() {
        return (None, 0.0);
    }
    let m = iq.len();
    let l = pn.len();
    let pn_energy: f32 = pn.iter().map(|&x| x * x).sum();
    if pn_energy <= 1e-12 {
        return (None, 0.0);
    }

    let n_fft = (m + l).next_power_of_two();
    let mut a = vec![[0.0f32; 2]; n_fft];
    let mut b = vec![[0.0f32; 2]; n_fft];
    a[..m].copy_from_slice(iq);
    for (k, &p) in pn.iter().enumerate() {
        b[k] = [p, 0.0];
    }
    fft_radix2(&mut a, false);
    fft_radix2(&mut b, false);
    for k in 0..n_fft {
        let [ar, ai] = a[k];
        let [br, bi] = b[k];
        // A * conj(B)
        a[k] = [ar * br + ai * bi, ai * br - ar * bi];
    }
    fft_radix2(&mut a, true);

    let mut sig_e: f32 = iq[..l].iter().map(|&[i, q]| i * i + q * q).sum();
    let mut best_idx = 0usize;
    let mut best_rho = 0.0f32;

    for start in 0..=(m - l) {
        if start > 0 {
            let [pi, pq] = iq[start - 1];
            let [ni, nq] = iq[start + l - 1];
            sig_e = (sig_e + (ni * ni + nq * nq) - (pi * pi + pq * pq)).max(0.0);
        }
        let [c_re, c_im] = a[start];
        let rho = (c_re * c_re + c_im * c_im).sqrt() / ((pn_energy * sig_e).sqrt() + 1e-9);
        if rho > best_rho {
            best_rho = rho;
            best_idx = start;
        }
    }

    if best_rho >= 0.7 {
        (Some(best_idx), best_rho)
    } else {
        (None, best_rho)
    }
}

pub fn synth_dtmb_tds_frame_iq(pn_len: usize, data_len: usize) -> Vec<[f32; 2]> {
    use std::f32::consts::TAU;
    let pn = generate_dtmb_pn_sequence(pn_len);
    let mut out = Vec::with_capacity(16 + pn_len + data_len);
    out.extend(std::iter::repeat_n([0.1f32, -0.1f32], 16));
    out.extend(pn.into_iter().map(|v| [v, 0.0]));
    for k in 0..data_len {
        let ang = TAU * 11.0 * (k as f32) / (data_len.max(1) as f32);
        out.push([0.5 * ang.cos(), 0.5 * ang.sin()]);
    }
    out
}

pub fn decode_dtmb_frame(iq: &[[f32; 2]], params: &DtmbParams) -> DtmbMetadata {
    let pn = generate_dtmb_pn_sequence(params.pn_mode.len());
    let (idx, rho) = detect_dtmb_pn_header(iq, &pn);
    DtmbMetadata {
        pn_mode: format!("PN{}", params.pn_mode.len()),
        constellation: format!("{:?}", params.constellation),
        ldpc_rate: params.ldpc_rate_label.clone(),
        pn_header_idx: idx,
        pn_correlation: rho,
        locked: idx.is_some(),
    }
}
