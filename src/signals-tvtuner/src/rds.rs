use serde::{Deserialize, Serialize};
use std::f32::consts::TAU;

pub const RDS_SUBCARRIER_HZ: f32 = 57_000.0;
pub const RDS_BITRATE_BPS: f32 = 1_187.5;

/// Standard RDS/RBDS 10-bit block offset words (IEC 62106 / NRSC-4).
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum RdsOffset {
    A,
    B,
    C,
    Cp,
    D,
}

impl RdsOffset {
    pub const fn word(self) -> u16 {
        match self {
            RdsOffset::A => 0x0FC,
            RdsOffset::B => 0x198,
            RdsOffset::C => 0x168,
            RdsOffset::Cp => 0x350,
            RdsOffset::D => 0x1B4,
        }
    }
}

/// Compute the 10-bit RDS/RBDS CRC checkword over a 16-bit data word
/// using generator polynomial `x^10 + x^8 + x^7 + x^5 + x^4 + x^3 + 1` (`0x5B9`).
pub fn rds_crc10(data16: u16) -> u16 {
    let mut reg: u32 = u32::from(data16) << 10;
    let poly: u32 = 0x5B9;
    for shift in (0..16).rev() {
        if (reg & (1 << (shift + 10))) != 0 {
            reg ^= poly << shift;
        }
    }
    (reg & 0x3FF) as u16
}

/// Encode a 16-bit word + 10-bit CRC XOR offset word into a 26-bit RDS block.
pub fn encode_rds_block(data16: u16, offset: RdsOffset) -> u32 {
    let check = rds_crc10(data16) ^ offset.word();
    (u32::from(data16) << 10) | u32::from(check & 0x3FF)
}

/// Verify and decode a 26-bit RDS block against an expected offset word.
pub fn decode_rds_block(block26: u32, expected: RdsOffset) -> Option<u16> {
    let data16 = ((block26 >> 10) & 0xFFFF) as u16;
    let rx_check = (block26 & 0x3FF) as u16;
    let syndrome = rx_check ^ rds_crc10(data16) ^ expected.word();
    if syndrome == 0 {
        Some(data16)
    } else {
        None
    }
}

/// Decode US RBDS PI code (`0x1000..=0x994F`) to 4-letter `K...` / `W...` callsign.
pub fn rbds_callsign_from_pi(pi: u16) -> String {
    const LETTERS: &[u8; 26] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    let (prefix, code) = if (0x1000..=0x54A7).contains(&pi) {
        ('K', pi - 0x1000)
    } else if (0x54A8..=0x994F).contains(&pi) {
        ('W', pi - 0x54A8)
    } else {
        return format!("PI-{pi:04X}");
    };
    let c1 = (code / 676) as usize;
    let rem = code % 676;
    let c2 = (rem / 26) as usize;
    let c3 = (rem % 26) as usize;
    if c1 < 26 && c2 < 26 && c3 < 26 {
        format!(
            "{prefix}{}{}{}",
            LETTERS[c1] as char, LETTERS[c2] as char, LETTERS[c3] as char
        )
    } else {
        format!("PI-{pi:04X}")
    }
}

/// Encode a 4-letter US `K...` or `W...` callsign into its standard RBDS PI code.
pub fn pi_from_rbds_callsign(callsign: &str) -> Option<u16> {
    let bytes = callsign.trim().as_bytes();
    if bytes.len() != 4 {
        return None;
    }
    let base = match bytes[0].to_ascii_uppercase() {
        b'K' => 0x1000u16,
        b'W' => 0x54A8u16,
        _ => return None,
    };
    let idx = |b: u8| -> Option<u16> {
        let u = b.to_ascii_uppercase();
        if u.is_ascii_uppercase() {
            Some(u16::from(u - b'A'))
        } else {
            None
        }
    };
    let c1 = idx(bytes[1])?;
    let c2 = idx(bytes[2])?;
    let c3 = idx(bytes[3])?;
    Some(base + c1 * 676 + c2 * 26 + c3)
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RdsMetadata {
    pub pi_code: u16,
    pub rbds_callsign: String,
    pub pty: u8,
    pub program_service: String,
    pub radio_text: String,
    pub groups_decoded: u64,
    pub is_rbds: bool,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq)]
enum RdsSyncState {
    SearchingA,
    CollectB,
    CollectC,
    CollectD,
}

pub struct RdsDecoder {
    ps_buf: [u8; 8],
    rt_buf: [u8; 64],
    shift_reg: u32,
    bit_count: u8,
    sync_state: RdsSyncState,
    blocks: [u32; 4],
    mpx_buf: Vec<f32>,
    mpx_phase: f64,
    mpx_q_err: f64,
    q_hist: Vec<[f32; 2]>,
    best_phase: Option<usize>,
    prev_sym: [[f32; 2]; 4],
    pub meta: RdsMetadata,
}

impl Default for RdsDecoder {
    fn default() -> Self {
        Self::new(true)
    }
}

impl RdsDecoder {
    pub fn new(is_rbds: bool) -> Self {
        Self {
            ps_buf: *b"        ",
            rt_buf: [b' '; 64],
            shift_reg: 0,
            bit_count: 0,
            sync_state: RdsSyncState::SearchingA,
            blocks: [0; 4],
            mpx_buf: Vec::new(),
            mpx_phase: 0.0,
            mpx_q_err: 0.0,
            q_hist: Vec::new(),
            best_phase: None,
            prev_sym: [[0.0, 0.0]; 4],
            meta: RdsMetadata {
                is_rbds,
                program_service: "        ".into(),
                ..Default::default()
            },
        }
    }

    /// Stateful 57 kHz quadrature biphase (Manchester) BPSK demodulator with 4-phase quarter-bit
    /// timing recovery + sliding-window CRC-10 across arbitrary MPX chunk sizes.
    pub fn push_mpx(&mut self, mpx: &[f32], fs_hz: f32) -> usize {
        if mpx.is_empty() || fs_hz <= 2.0 * RDS_SUBCARRIER_HZ {
            return 0;
        }
        self.mpx_buf.extend_from_slice(mpx);
        // Quarter-bit rate = 4 * 1187.5 = 4750 Hz
        let spq_exact = f64::from(fs_hz) / (4.0 * f64::from(RDS_BITRATE_BPS));
        let dphase = std::f64::consts::TAU * f64::from(RDS_SUBCARRIER_HZ) / f64::from(fs_hz);
        let mut consumed = 0usize;
        loop {
            let target = spq_exact + self.mpx_q_err;
            let spq = target.round().max(1.0) as usize;
            if consumed + spq > self.mpx_buf.len() {
                break;
            }
            self.mpx_q_err = target - (spq as f64);
            let mut acc_re = 0.0f32;
            let mut acc_im = 0.0f32;
            for &s in &self.mpx_buf[consumed..consumed + spq] {
                let ang = self.mpx_phase as f32;
                acc_re += s * ang.cos();
                acc_im -= s * ang.sin();
                self.mpx_phase = (self.mpx_phase + dphase) % std::f64::consts::TAU;
            }
            self.q_hist.push([acc_re, acc_im]);
            consumed += spq;
        }
        if consumed > 0 {
            self.mpx_buf.drain(..consumed);
        }

        // Need at least 7 quarter-bits to evaluate all 4 timing phases (0..4)
        if self.q_hist.len() < 7 {
            return 0;
        }
        let usable_bits = (self.q_hist.len() - 3) / 4;
        if usable_bits == 0 {
            return 0;
        }

        let mut phase_bits: [Vec<u8>; 4] = [
            Vec::with_capacity(usable_bits),
            Vec::with_capacity(usable_bits),
            Vec::with_capacity(usable_bits),
            Vec::with_capacity(usable_bits),
        ];
        let mut phase_energy = [0.0f32; 4];

        for b in 0..usable_bits {
            let base = b * 4;
            for p in 0..4 {
                let q0 = self.q_hist[base + p];
                let q1 = self.q_hist[base + p + 1];
                let q2 = self.q_hist[base + p + 2];
                let q3 = self.q_hist[base + p + 3];
                // Biphase (Manchester): first half-bit minus second half-bit
                let s_re = (q0[0] + q1[0]) - (q2[0] + q3[0]);
                let s_im = (q0[1] + q1[1]) - (q2[1] + q3[1]);
                let prev = self.prev_sym[p];
                let dot = s_re * prev[0] + s_im * prev[1];
                phase_bits[p].push(if dot < 0.0 { 1 } else { 0 });
                phase_energy[p] += s_re * s_re + s_im * s_im;
                self.prev_sym[p] = [s_re, s_im];
            }
        }
        self.q_hist.drain(..usable_bits * 4);

        let chosen = match self.best_phase {
            None => phase_energy
                .iter()
                .enumerate()
                .max_by(|a, b| a.1.total_cmp(b.1))
                .map(|(i, _)| i)
                .unwrap_or(0),
            Some(cur) => {
                let mut best = cur;
                let mut best_e = phase_energy[cur];
                for (p, &e) in phase_energy.iter().enumerate() {
                    if e > best_e * 1.25 {
                        best_e = e;
                        best = p;
                    }
                }
                best
            }
        };
        self.best_phase = Some(chosen);
        self.push_bits(&phase_bits[chosen])
    }

    /// Sliding-window 26-bit CRC-10 synchronizer (`A -> B -> C/C' -> D`) over demodulated RDS bits.
    /// Returns the number of complete 104-bit groups decoded.
    pub fn push_bits(&mut self, bits: &[u8]) -> usize {
        let mut decoded = 0usize;
        for &bit in bits {
            self.shift_reg = ((self.shift_reg << 1) | u32::from(bit & 1)) & 0x03FF_FFFF;
            self.bit_count = self.bit_count.saturating_add(1);
            match self.sync_state {
                RdsSyncState::SearchingA => {
                    if self.bit_count >= 26
                        && decode_rds_block(self.shift_reg, RdsOffset::A).is_some()
                    {
                        self.blocks[0] = self.shift_reg;
                        self.bit_count = 0;
                        self.sync_state = RdsSyncState::CollectB;
                    }
                }
                RdsSyncState::CollectB => {
                    if self.bit_count == 26 {
                        if decode_rds_block(self.shift_reg, RdsOffset::B).is_some() {
                            self.blocks[1] = self.shift_reg;
                            self.bit_count = 0;
                            self.sync_state = RdsSyncState::CollectC;
                        } else {
                            self.sync_state = RdsSyncState::SearchingA;
                        }
                    }
                }
                RdsSyncState::CollectC => {
                    if self.bit_count == 26 {
                        if decode_rds_block(self.shift_reg, RdsOffset::C).is_some()
                            || decode_rds_block(self.shift_reg, RdsOffset::Cp).is_some()
                        {
                            self.blocks[2] = self.shift_reg;
                            self.bit_count = 0;
                            self.sync_state = RdsSyncState::CollectD;
                        } else {
                            self.sync_state = RdsSyncState::SearchingA;
                        }
                    }
                }
                RdsSyncState::CollectD => {
                    if self.bit_count == 26 {
                        if decode_rds_block(self.shift_reg, RdsOffset::D).is_some() {
                            self.blocks[3] = self.shift_reg;
                            if self.process_group(self.blocks) {
                                decoded += 1;
                            }
                        }
                        self.bit_count = 0;
                        self.sync_state = RdsSyncState::SearchingA;
                    }
                }
            }
        }
        decoded
    }

    /// Decode a 4-block (104-bit) RDS/RBDS group `[b1, b2, b3, b4]`.
    pub fn process_group(&mut self, blocks: [u32; 4]) -> bool {
        let Some(pi) = decode_rds_block(blocks[0], RdsOffset::A) else {
            return false;
        };
        let Some(b2) = decode_rds_block(blocks[1], RdsOffset::B) else {
            return false;
        };
        let version_b = (b2 & 0x0800) != 0;
        let Some(b3) = decode_rds_block(
            blocks[2],
            if version_b { RdsOffset::Cp } else { RdsOffset::C },
        ) else {
            return false;
        };
        let Some(b4) = decode_rds_block(blocks[3], RdsOffset::D) else {
            return false;
        };

        self.meta.pi_code = pi;
        if self.meta.is_rbds {
            self.meta.rbds_callsign = rbds_callsign_from_pi(pi);
        }
        self.meta.pty = ((b2 >> 5) & 0x1F) as u8;
        let group_type = (b2 >> 12) & 0x0F;

        match group_type {
            0 => {
                // Group 0A/0B: 2 Program Service (PS) characters per group in block 4
                let seg = (b2 & 0x03) as usize;
                self.ps_buf[seg * 2] = ((b4 >> 8) & 0xFF) as u8;
                self.ps_buf[seg * 2 + 1] = (b4 & 0xFF) as u8;
                self.meta.program_service = String::from_utf8_lossy(&self.ps_buf).into_owned();
            }
            2 => {
                // Group 2A/2B: RadioText (RT)
                let seg = (b2 & 0x0F) as usize;
                if !version_b && seg * 4 + 3 < 64 {
                    self.rt_buf[seg * 4] = ((b3 >> 8) & 0xFF) as u8;
                    self.rt_buf[seg * 4 + 1] = (b3 & 0xFF) as u8;
                    self.rt_buf[seg * 4 + 2] = ((b4 >> 8) & 0xFF) as u8;
                    self.rt_buf[seg * 4 + 3] = (b4 & 0xFF) as u8;
                } else if version_b && seg * 2 + 1 < 64 {
                    self.rt_buf[seg * 2] = ((b4 >> 8) & 0xFF) as u8;
                    self.rt_buf[seg * 2 + 1] = (b4 & 0xFF) as u8;
                }
                self.meta.radio_text = String::from_utf8_lossy(&self.rt_buf).trim_end().to_string();
            }
            _ => {}
        }

        self.meta.groups_decoded += 1;
        true
    }
}

/// Encode 4 26-bit RDS blocks into a 104-bit MSB-first stream.
pub fn encode_rds_group_bits(blocks: [u32; 4]) -> Vec<u8> {
    let mut bits = Vec::with_capacity(104);
    for blk in blocks {
        for shift in (0..26).rev() {
            bits.push(((blk >> shift) & 1) as u8);
        }
    }
    bits
}

/// Synthesize a baseband FM IQ signal with a 19 kHz stereo pilot and 57 kHz differential-BPSK RDS subcarrier.
pub fn synth_fm_rds_iq(bits: &[u8], fs_hz: f32, freq_dev_hz: f32) -> Vec<[f32; 2]> {
    let spb_exact = f64::from(fs_hz) / f64::from(RDS_BITRATE_BPS);
    let mut iq = Vec::with_capacity(((bits.len() as f64) * spb_exact) as usize + 16);
    let dt = 1.0 / fs_hz;
    let mut rf_phase = 0.0f32;
    let mut diff_state = 1.0f32;
    let mut n = 0usize;
    let mut bit_err = 0.0f64;
    for &b in bits {
        if (b & 1) == 1 {
            diff_state = -diff_state;
        }
        let target = spb_exact + bit_err;
        let spb = target.round().max(8.0) as usize;
        bit_err = target - (spb as f64);
        for k in 0..spb {
            let t = (n as f32) * dt;
            let pilot = 0.1 * (TAU * 19_000.0 * t).sin();
            let biphase = if k < spb / 2 { diff_state } else { -diff_state };
            let rds_sub = 0.25 * biphase * (TAU * RDS_SUBCARRIER_HZ * t).cos();
            let mpx = pilot + rds_sub;
            rf_phase += TAU * freq_dev_hz * mpx * dt;
            iq.push([rf_phase.cos(), rf_phase.sin()]);
            n += 1;
        }
    }
    iq
}

/// Demodulate 57 kHz BPSK RDS/RBDS subcarrier from FM MPX baseband samples using quadrature I/Q correlation.
pub fn demodulate_57khz_subcarrier(mpx: &[f32], fs_hz: f32) -> Vec<u8> {
    if mpx.is_empty() || fs_hz <= 2.0 * RDS_SUBCARRIER_HZ {
        return Vec::new();
    }
    let samples_per_bit = (fs_hz / RDS_BITRATE_BPS).round().max(1.0) as usize;
    let mut bits = Vec::new();
    let mut prev_re = 0.0f32;
    let mut prev_im = 0.0f32;
    for (idx, chunk) in mpx.chunks(samples_per_bit).enumerate() {
        if chunk.len() < samples_per_bit / 2 {
            break;
        }
        let mut acc_re = 0.0f32;
        let mut acc_im = 0.0f32;
        for (j, &s) in chunk.iter().enumerate() {
            let n = (idx * samples_per_bit + j) as f32;
            let ang = TAU * RDS_SUBCARRIER_HZ * n / fs_hz;
            acc_re += s * ang.cos();
            acc_im -= s * ang.sin();
        }
        let dot = acc_re * prev_re + acc_im * prev_im;
        let bit = if dot < 0.0 { 1 } else { 0 };
        prev_re = acc_re;
        prev_im = acc_im;
        bits.push(bit);
    }
    bits
}
