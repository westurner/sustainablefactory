use std::io::{self, Write};

// ============================================================================
// 1. L1-Resident 52-Branch Ramsey Convolutional De-interleaver (B=52, M=4)
//    Propagates (byte, vrc_erasure_flag) pairs with zero heap allocations.
// ============================================================================
const B: usize = 52;
const M: usize = 4;
// Total delay cells = sum_{i=0}^{51} (51 - i) * 4 = 52 * 51 * 2 = 5304
const DEINT_BUF_LEN: usize = B * (B - 1) * M / 2;

pub struct RamseyDeinterleaver52 {
    buf: [(u8, bool); DEINT_BUF_LEN],
    offsets: [usize; B],
    lengths: [usize; B],
    heads: [usize; B],
    branch: usize,
}

impl RamseyDeinterleaver52 {
    pub fn new() -> Self {
        let mut offsets = [0usize; B];
        let mut lengths = [0usize; B];
        let mut cur = 0usize;
        for i in 0..B {
            let len = (B - 1 - i) * M;
            offsets[i] = cur;
            lengths[i] = len;
            cur += len;
        }
        Self {
            buf: [(0, false); DEINT_BUF_LEN],
            offsets,
            lengths,
            heads: [0; B],
            branch: 0,
        }
    }

    #[inline(always)]
    pub fn push_byte(&mut self, byte: u8, is_erasure: bool) -> (u8, bool) {
        let b = self.branch;
        self.branch = if b + 1 == B { 0 } else { b + 1 };

        let len = self.lengths[b];
        if len == 0 {
            return (byte, is_erasure); // Branch 51 has 0 delay
        }
        let idx = self.offsets[b] + self.heads[b];
        let out = self.buf[idx];
        self.buf[idx] = (byte, is_erasure);
        self.heads[b] = if self.heads[b] + 1 == len { 0 } else { self.heads[b] + 1 };
        out
    }

    /// Reset commutator on ATSC Data Field Sync
    #[inline]
    pub fn reset_commutator(&mut self) {
        self.branch = 0;
    }
}

// ============================================================================
// 2. GF(256) Arithmetic (Primitive Poly 0x11D, alpha = 2) & RS(207, 187)
//    Supports Zero-Syndrome Fast-Path + VRC/QCI Erasure-Seeded Decoding.
// ============================================================================
pub struct Gf256 {
    exp: [u8; 512],
    log: [u8; 256],
}

impl Gf256 {
    pub fn new() -> Self {
        let mut exp = [0u8; 512];
        let mut log = [0u8; 256];
        let mut x: u16 = 1;
        for i in 0..255 {
            exp[i] = x as u8;
            exp[i + 255] = x as u8;
            log[x as usize] = i as u8;
            x <<= 1;
            if x & 0x100 != 0 {
                x ^= 0x11D; // ATSC A/53 primitive polynomial
            }
        }
        Self { exp, log }
    }

    #[inline(always)]
    fn mul(&self, a: u8, b: u8) -> u8 {
        if a == 0 || b == 0 { 0 } else { self.exp[self.log[a as usize] as usize + self.log[b as usize] as usize] }
    }

    #[inline(always)]
    fn inv(&self, a: u8) -> u8 {
        debug_assert!(a != 0);
        self.exp[255 - self.log[a as usize] as usize]
    }
}

pub struct Rs207_187 {
    gf: Gf256,
}

impl Rs207_187 {
    pub fn new() -> Self {
        Self { gf: Gf256::new() }
    }

    /// Decode a 207-byte RS block in-place using optional VRC/QCI erasure positions.
    /// Returns Ok(num_corrections) or Err(()) if uncorrectable (2e + s > 20).
    pub fn decode(&self, block: &mut [u8; 207], erasures: &[usize]) -> Result<usize, ()> {
        // 1. Compute 20 syndromes S_j = R(alpha^j) for j = 0..20 (FCR b = 0)
        let mut syn = [0u8; 20];
        let mut nonzero = false;
        for j in 0..20 {
            let root = self.gf.exp[j];
            let mut acc = 0u8;
            for &byte in block.iter() {
                acc = self.gf.mul(acc, root) ^ byte;
            }
            syn[j] = acc;
            if acc != 0 { nonzero = true; }
        }

        // Fast-path: >99% of locked segments have zero syndromes
        if !nonzero {
            return Ok(0);
        }

        // Cap erasures at 20 (2t)
        let n_erasures = erasures.len().min(20);

        // 2. Seed error-locator polynomial Lambda(x) with VRC erasure locator Gamma(x)
        let mut lambda = [0u8; 21];
        lambda[0] = 1;
        for &pos in &erasures[..n_erasures] {
            let x_loc = self.gf.exp[206 - pos]; // alpha^(206 - pos)
            for k in (1..=n_erasures).rev() {
                lambda[k] ^= self.gf.mul(lambda[k - 1], x_loc);
            }
        }

        // 3. Erasure-seeded Berlekamp-Massey for remaining unknown errors
        let mut b_poly = lambda;
        let mut l = n_erasures;
        let mut shift = 1usize;

        for k in n_erasures..20 {
            let mut disc = syn[k];
            for i in 1..=l {
                disc ^= self.gf.mul(lambda[i], syn[k - i]);
            }
            if disc != 0 {
                let t_poly = lambda;
                for i in 0..=(20 - shift) {
                    if b_poly[i] != 0 {
                        lambda[i + shift] ^= self.gf.mul(disc, b_poly[i]);
                    }
                }
                if 2 * l <= k + n_erasures {
                    l = k + 1 + n_erasures - l;
                    let inv_d = self.gf.inv(disc);
                    for i in 0..=20 {
                        b_poly[i] = self.gf.mul(t_poly[i], inv_d);
                    }
                    shift = 1;
                } else {
                    shift += 1;
                }
            } else {
                shift += 1;
            }
        }

        if l > 20 { return Err(()); }

        // 4. Chien search: find roots of Lambda(x) in {0..207}
        let mut err_pos = [0usize; 20];
        let mut n_err = 0usize;
        for pos in 0..207 {
            let x_inv = self.gf.exp[(255 - (206 - pos)) % 255];
            let mut eval = lambda[0];
            let mut x_pow = x_inv;
            for i in 1..=l {
                eval ^= self.gf.mul(lambda[i], x_pow);
                x_pow = self.gf.mul(x_pow, x_inv);
            }
            if eval == 0 {
                if n_err >= 20 { return Err(()); }
                err_pos[n_err] = pos;
                n_err += 1;
            }
        }
        if n_err != l { return Err(()); }

        // 5. Forney algorithm: compute error magnitudes & apply corrections
        // Omega(x) = S(x) * Lambda(x) mod x^20
        let mut omega = [0u8; 20];
        for i in 0..20 {
            let mut acc = 0u8;
            for j in 0..=i.min(l) {
                acc ^= self.gf.mul(syn[i - j], lambda[j]);
            }
            omega[i] = acc;
        }

        for &pos in &err_pos[..n_err] {
            let x_inv = self.gf.exp[(255 - (206 - pos)) % 255];
            let x_loc = self.gf.exp[206 - pos];

            let mut num = 0u8;
            let mut xp = 1u8;
            for i in 0..20 {
                num ^= self.gf.mul(omega[i], xp);
                xp = self.gf.mul(xp, x_inv);
            }

            // Formal derivative Lambda'(x) in GF(2^8): odd terms only
            let mut den = 0u8;
            let mut xp_even = 1u8;
            let x_inv2 = self.gf.mul(x_inv, x_inv);
            for i in (1..=l).step_by(2) {
                den ^= self.gf.mul(lambda[i], xp_even);
                xp_even = self.gf.mul(xp_even, x_inv2);
            }
            if den == 0 { return Err(()); }

            // FCR b = 0 -> e_k = X_k * Omega(X_k^-1) / Lambda'(X_k^-1)
            let mag = self.gf.mul(x_loc, self.gf.mul(num, self.gf.inv(den)));
            block[pos] ^= mag;
        }
        Ok(n_err)
    }
}

// ============================================================================
// 3. ATSC PN16 De-randomizer (Precomputed Field LUT) + 188-Byte TS Muxer
// ============================================================================
const SEGMENTS_PER_FIELD: usize = 312;
const PAYLOAD_BYTES: usize = 187;

pub struct AtscTsMuxer {
    prbs_lut: Vec<u8>, // 312 * 187 = 58,344 bytes
    seg_idx: usize,
}

impl AtscTsMuxer {
    pub fn new() -> Self {
        // Generate exact A/53 PN16 sequence: X^16+X^13+X^12+X^11+X^7+X^6+X^3+X+1, init 0xF180
        let mut lut = vec![0u8; SEGMENTS_PER_FIELD * PAYLOAD_BYTES];
        let mut reg: u16 = 0xF180;
        for byte in lut.iter_mut() {
            // A/53 output byte taps from shift register
            let out_byte =
                (((reg >> 7) & 1) << 7) | (((reg >> 6) & 1) << 6) |
                (((reg >> 5) & 1) << 5) | (((reg >> 4) & 1) << 4) |
                (((reg >> 3) & 1) << 3) | (((reg >> 2) & 1) << 2) |
                (((reg >> 1) & 1) << 1) |  (reg & 1);
            *byte = out_byte as u8;
            for _ in 0..8 {
                let fb = ((reg >> 15) ^ (reg >> 12) ^ (reg >> 11) ^ (reg >> 10)
                        ^ (reg >> 6)  ^ (reg >> 5)  ^ (reg >> 2)  ^ (reg >> 0)) & 1;
                reg = (reg << 1) | fb;
            }
        }
        Self { prbs_lut: lut, seg_idx: 0 }
    }

    pub fn reset_field(&mut self) {
        self.seg_idx = 0;
    }

    /// De-randomize 187 RS payload bytes, prepend 0x47 sync byte, and emit 188-byte MPEG-2 TS packet.
    pub fn emit_ts_packet<W: Write>(
        &mut self,
        rs_payload: &[u8; 187],
        uncorrectable: bool,
        out: &mut W,
    ) -> io::Result<()> {
        let mut ts = [0u8; 188];
        ts[0] = 0x47; // MPEG-2 Transport Stream sync byte
        let lut_off = self.seg_idx * PAYLOAD_BYTES;
        for i in 0..PAYLOAD_BYTES {
            ts[1 + i] = rs_payload[i] ^ self.prbs_lut[lut_off + i];
        }
        if uncorrectable {
            ts[1] |= 0x80; // Set Transport Error Indicator (TEI) bit
        }
        self.seg_idx = (self.seg_idx + 1) % SEGMENTS_PER_FIELD;
        out.write_all(&ts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use rstest::rstest;

    /// Helper: systematic RS(207, 187) encoder over GF(256) (poly 0x11D, FCR b=0)
    /// so tests can construct valid codewords and inject controlled errors/erasures.
    fn rs_encode_systematic(msg: &[u8; 187]) -> [u8; 207] {
        let gf = Gf256::new();
        // Generator g(x) = prod_{j=0}^{19} (x - alpha^j)
        let mut gen_poly = [0u8; 21];
        gen_poly[0] = 1;
        for j in 0..20 {
            let root = gf.exp[j];
            for k in (1..=j + 1).rev() {
                gen_poly[k] = gen_poly[k - 1] ^ gf.mul(gen_poly[k], root);
            }
            gen_poly[0] = gf.mul(gen_poly[0], root);
        }

        let mut parity = [0u8; 20];
        for &byte in msg.iter() {
            let feedback = byte ^ parity[19];
            for k in (1..20).rev() {
                parity[k] = parity[k - 1] ^ gf.mul(gen_poly[k], feedback);
            }
            parity[0] = gf.mul(gen_poly[0], feedback);
        }

        let mut cw = [0u8; 207];
        cw[..187].copy_from_slice(msg);
        for i in 0..20 {
            cw[187 + i] = parity[19 - i];
        }
        cw
    }

    #[test]
    fn test_ramsey_deinterleaver_branch_delays_and_erasures() {
        let mut deint = RamseyDeinterleaver52::new();
        // Push 52 * (51 * 4 + 1) bytes; track branch 0 (delay 204) and branch 51 (delay 0)
        let total_cycles = 205;
        let mut b0_out = Vec::new();
        let mut b51_out = Vec::new();

        for cycle in 0..total_cycles {
            for b in 0..52 {
                let val = (cycle & 0xFF) as u8;
                let flag = (cycle % 7) == 0;
                let (out_b, out_f) = deint.push_byte(val, flag);
                if b == 0 { b0_out.push((out_b, out_f)); }
                if b == 51 { b51_out.push((out_b, out_f)); }
            }
        }
        // Branch 51 has 0 delay -> immediate output
        assert_eq!(b51_out[0], (0, true));
        assert_eq!(b51_out[7], (7, true));
        // Branch 0 has 51 * 4 = 204 cycles of delay
        assert_eq!(b0_out[203], (0, false));
        assert_eq!(b0_out[204], (0, true));
    }

    #[rstest]
    #[case(0, 0, true)]    // Zero-syndrome fast-path
    #[case(10, 0, true)]   // Max hard-decision unknown errors (2*10 + 0 = 20)
    #[case(0, 20, true)]   // Max VRC/QCI erasures (0 + 20 = 20, 2x hard capacity)
    #[case(5, 10, true)]   // Mixed errors + erasures (2*5 + 10 = 20)
    #[case(11, 0, false)]  // Exceeds hard-decision limit (2*11 = 22 > 20)
    #[case(6, 10, false)]  // Exceeds mixed limit (2*6 + 10 = 22 > 20)
    fn test_rs207_187_errors_and_erasures(
        #[case] n_unknown_err: usize,
        #[case] n_erasures: usize,
        #[case] should_succeed: bool,
    ) {
        let rs = Rs207_187::new();
        let mut msg = [0u8; 187];
        for i in 0..187 { msg[i] = ((i * 37 + 13) & 0xFF) as u8; }
        let clean = rs_encode_systematic(&msg);
        let mut corrupted = clean;

        // Inject erasures at positions 0..n_erasures
        let mut erasure_pos = Vec::new();
        for i in 0..n_erasures {
            let pos = i * 5;
            corrupted[pos] ^= 0xA5;
            erasure_pos.push(pos);
        }
        // Inject unknown errors at disjoint positions
        for i in 0..n_unknown_err {
            let pos = 120 + i * 3;
            corrupted[pos] ^= 0x5A;
        }

        let res = rs.decode(&mut corrupted, &erasure_pos);
        if should_succeed {
            assert!(res.is_ok(), "Expected RS recovery for e={n_unknown_err}, s={n_erasures}");
            assert_eq!(corrupted, clean, "Decoded codeword must match original byte-for-byte");
        } else {
            // Either returns Err(()) or fails to match clean codeword
            assert!(res.is_err() || corrupted != clean);
        }
    }

    #[test]
    fn test_atsc_ts_muxer_framing_and_tei() {
        let mut muxer = AtscTsMuxer::new();
        let payload = [0x11u8; 187];
        let mut out = Vec::new();

        muxer.emit_ts_packet(&payload, false, &mut out).unwrap();
        assert_eq!(out.len(), 188);
        assert_eq!(out[0], 0x47);
        let first_byte_clean = out[1];

        let mut out_err = Vec::new();
        muxer.reset_field();
        muxer.emit_ts_packet(&payload, true, &mut out_err).unwrap();
        assert_eq!(out_err[0], 0x47);
        assert_eq!(out_err[1], first_byte_clean | 0x80); // TEI bit set
    }
}


pub struct AtscFecPipeline {
    deint: RamseyDeinterleaver52,
    rs: Rs207_187,
    muxer: AtscTsMuxer,
}

impl AtscFecPipeline {
    pub fn new() -> Self {
        Self {
            deint: RamseyDeinterleaver52::new(),
            rs: Rs207_187::new(),
            muxer: AtscTsMuxer::new(),
        }
    }

    pub fn on_field_sync(&mut self) {
        self.deint.reset_commutator();
        self.muxer.reset_field();
    }

    /// Process one 828-dibit Data Segment from WGSL and emit one 188-byte MPEG-2 TS packet.
    pub fn process_segment<W: Write>(
        &mut self,
        wgsl_dibits: &[u32; 828],
        out: &mut W,
    ) -> io::Result<Result<usize, ()>> {
        let mut rs_block = [0u8; 207];
        let mut erasures = Vec::with_capacity(20);

        for byte_idx in 0..207 {
            let base = byte_idx * 4;
            let d0 = wgsl_dibits[base];
            let d1 = wgsl_dibits[base + 1];
            let d2 = wgsl_dibits[base + 2];
            let d3 = wgsl_dibits[base + 3];

            let raw_byte = (((d0 & 3) << 6) | ((d1 & 3) << 4) | ((d2 & 3) << 2) | (d3 & 3)) as u8;
            let raw_erasure = ((d0 | d1 | d2 | d3) & 4) != 0;

            let (deint_byte, deint_erasure) = self.deint.push_byte(raw_byte, raw_erasure);
            rs_block[byte_idx] = deint_byte;
            if deint_erasure && erasures.len() < 20 {
                erasures.push(byte_idx);
            }
        }

        let decode_res = self.rs.decode(&mut rs_block, &erasures);
        let uncorrectable = decode_res.is_err();
        let payload: &[u8; 187] = rs_block[..187].try_into().unwrap();
        self.muxer.emit_ts_packet(payload, uncorrectable, out)?;
        Ok(decode_res)
    }
}
