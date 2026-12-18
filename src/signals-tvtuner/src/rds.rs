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

pub struct RdsDecoder {
    ps_buf: [u8; 8],
    rt_buf: [u8; 64],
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
            meta: RdsMetadata {
                is_rbds,
                program_service: "        ".into(),
                ..Default::default()
            },
        }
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

/// Demodulate 57 kHz BPSK RDS/RBDS subcarrier from FM MPX baseband samples.
pub fn demodulate_57khz_subcarrier(mpx: &[f32], fs_hz: f32) -> Vec<u8> {
    if mpx.is_empty() || fs_hz <= 2.0 * RDS_SUBCARRIER_HZ {
        return Vec::new();
    }
    let samples_per_bit = (fs_hz / RDS_BITRATE_BPS).round().max(1.0) as usize;
    let mut bits = Vec::new();
    let mut prev_sym = 0.0f32;
    for (idx, chunk) in mpx.chunks(samples_per_bit).enumerate() {
        if chunk.len() < samples_per_bit / 2 {
            break;
        }
        let mut acc = 0.0f32;
        for (j, &s) in chunk.iter().enumerate() {
            let n = (idx * samples_per_bit + j) as f32;
            acc += s * (TAU * RDS_SUBCARRIER_HZ * n / fs_hz).cos();
        }
        let bit = if (acc >= 0.0) != (prev_sym >= 0.0) { 1 } else { 0 };
        prev_sym = acc;
        bits.push(bit);
    }
    bits
}
