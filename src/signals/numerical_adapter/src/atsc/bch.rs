/// ATSC A/322 BCH frame profile (t = 12 error-correcting capability).
#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum BchProfile {
    /// Short LDPC frame (N_inner = 16200): GF(2^14), poly x^14 + x^5 + x^3 + x + 1 (0x402B), 168 parity bits
    Short16200,
    /// Normal LDPC frame (N_inner = 64800): GF(2^16), poly x^16 + x^5 + x^3 + x^2 + 1 (0x1002D), 192 parity bits
    Normal64800,
}

pub struct Gf2m {
    order: usize, // 2^m - 1 (16383 or 65535)
    exp: Vec<u16>,
    log: Vec<u16>,
}

impl Gf2m {
    pub fn new(m: u32, prim_poly: u32) -> Self {
        let size = 1usize << m;
        let order = size - 1;
        let mut exp = vec![0u16; order * 2];
        let mut log = vec![0u16; size];

        let mut x: u32 = 1;
        for i in 0..order {
            exp[i] = x as u16;
            exp[i + order] = x as u16;
            log[x as usize] = i as u16;
            x <<= 1;
            if (x & (size as u32)) != 0 {
                x ^= prim_poly;
            }
        }
        Self { order, exp, log }
    }

    #[inline(always)]
    fn mul(&self, a: u16, b: u16) -> u16 {
        if a == 0 || b == 0 {
            0
        } else {
            self.exp[self.log[a as usize] as usize + self.log[b as usize] as usize]
        }
    }

    #[inline(always)]
    fn sq(&self, a: u16) -> u16 {
        if a == 0 {
            0
        } else {
            let l = self.log[a as usize] as usize;
            self.exp[(l * 2) % self.order]
        }
    }

    #[inline(always)]
    fn inv(&self, a: u16) -> u16 {
        debug_assert!(a != 0);
        self.exp[self.order - self.log[a as usize] as usize]
    }
}

pub struct Atsc3BchDecoder {
    gf: Gf2m,
    t: usize, // 12 for ATSC 3.0
}

impl Atsc3BchDecoder {
    pub fn new(profile: BchProfile) -> Self {
        let gf = match profile {
            BchProfile::Short16200 => Gf2m::new(14, 0x402B),
            BchProfile::Normal64800 => Gf2m::new(16, 0x1002D),
        };
        Self { gf, t: 12 }
    }

    /// Decode a packed MSB-first BCH codeword (`n_bits` total bits) in-place.
    /// Returns `Ok(flipped_bits)` or `Err(())` if more than `t = 12` bit errors occurred.
    pub fn decode_bits(&self, codeword: &mut [u8], n_bits: usize) -> Result<usize, ()> {
        let two_t = 2 * self.t;
        let mut syn = [0u16; 25]; // 1-indexed: syn[1..=24]
        let mut nonzero = false;

        // 1. Evaluate only odd syndromes S_1, S_3, ..., S_23 via Horner's method
        for j in (1..=two_t).step_by(2) {
            let root = self.gf.exp[j % self.gf.order];
            let mut acc = 0u16;
            for bit_idx in 0..n_bits {
                let bit = ((codeword[bit_idx / 8] >> (7 - (bit_idx % 8))) & 1) as u16;
                acc = self.gf.mul(acc, root) ^ bit;
            }
            syn[j] = acc;
            if acc != 0 {
                nonzero = true;
            }
        }

        // Fast-path: clean LDPC output
        if !nonzero {
            return Ok(0);
        }

        // Fill even syndromes via S_{2i} = S_i^2
        for j in (2..=two_t).step_by(2) {
            syn[j] = self.gf.sq(syn[j / 2]);
        }

        // 2. Binary Berlekamp-Massey (step by 2)
        let mut lambda = [0u16; 14];
        let mut b_poly = [0u16; 14];
        lambda[0] = 1;
        b_poly[0] = 1;
        let mut l = 0usize;
        let mut shift = 1usize;

        for k in (1..=two_t).step_by(2) {
            let mut disc = syn[k];
            for i in 1..=l {
                disc ^= self.gf.mul(lambda[i], syn[k - i]);
            }
            if disc != 0 {
                let t_poly = lambda;
                for i in 0..=(self.t.saturating_sub(shift)) {
                    if b_poly[i] != 0 && i + shift <= self.t {
                        lambda[i + shift] ^= self.gf.mul(disc, b_poly[i]);
                    }
                }
                if 2 * l < k {
                    l = k - l;
                    let inv_d = self.gf.inv(disc);
                    for i in 0..=self.t {
                        b_poly[i] = self.gf.mul(t_poly[i], inv_d);
                    }
                    shift = 2;
                } else {
                    shift += 2;
                }
            } else {
                shift += 2;
            }
        }

        if l == 0 || l > self.t {
            return Err(());
        }

        // 3. Chien search over bit positions 0..n_bits
        let mut err_positions = [0usize; 12];
        let mut found = 0usize;
        for bit_idx in 0..n_bits {
            let power = (n_bits - 1 - bit_idx) % self.gf.order;
            let x_inv = self.gf.exp[(self.gf.order - power) % self.gf.order];
            let mut eval = lambda[0];
            let mut x_pow = x_inv;
            for i in 1..=l {
                eval ^= self.gf.mul(lambda[i], x_pow);
                x_pow = self.gf.mul(x_pow, x_inv);
            }
            if eval == 0 {
                if found >= self.t {
                    return Err(());
                }
                err_positions[found] = bit_idx;
                found += 1;
            }
        }

        if found != l {
            return Err(());
        }

        // 4. Flip located error bits in-place
        for &pos in &err_positions[..found] {
            codeword[pos / 8] ^= 1 << (7 - (pos % 8));
        }
        Ok(found)
    }
}

#[cfg(test)]
mod tests {
use rstest::rstest;
use super::{Atsc3BchDecoder, BchProfile};

/// Flip bit `bit_idx` (MSB-first) in a packed byte slice.
fn flip_bit(buf: &mut [u8], bit_idx: usize) {
    buf[bit_idx / 8] ^= 1 << (7 - (bit_idx % 8));
}

#[rstest]
#[case(BchProfile::Short16200, 3240, 0, true)]    // Zero-syndrome fast-path
#[case(BchProfile::Short16200, 3240, 1, true)]    // Single bit error
#[case(BchProfile::Short16200, 3240, 6, true)]    // Mid-range burst
#[case(BchProfile::Short16200, 3240, 12, true)]   // Max t = 12 recovery
#[case(BchProfile::Short16200, 3240, 13, false)]  // Exceeds t = 12
#[case(BchProfile::Normal64800, 16200, 0, true)]  // Normal frame zero-syndrome
#[case(BchProfile::Normal64800, 16200, 12, true)] // Normal frame max t = 12
#[case(BchProfile::Normal64800, 16200, 13, false)]// Normal frame exceeds t = 12
fn test_atsc3_bch_error_recovery(
    #[case] profile: BchProfile,
    #[case] n_bits: usize,
    #[case] n_errors: usize,
    #[case] should_succeed: bool,
) {
    let bch = Atsc3BchDecoder::new(profile);
    // All-zero codeword is a valid BCH codeword for every ATSC 3.0 profile
    let clean = vec![0u8; n_bits / 8];
    let mut corrupted = clean.clone();

    // Inject `n_errors` distinct bit flips spread across the codeword
    let stride = (n_bits / (n_errors.max(1) + 1)).max(1);
    for e in 0..n_errors {
        flip_bit(&mut corrupted, (e + 1) * stride - 1);
    }

    let res = bch.decode_bits(&mut corrupted, n_bits);
    if should_succeed {
        assert_eq!(res, Ok(n_errors), "Expected exact recovery of {n_errors} bit errors");
        assert_eq!(corrupted, clean, "Decoded BCH codeword must match original bit-for-bit");
    } else {
        assert!(
            res.is_err() || corrupted != clean,
            "Decoder must not falsely report clean recovery for {n_errors} > 12 errors"
        );
    }
}

}
