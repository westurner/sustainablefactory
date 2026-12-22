//! LHAT-v3, LHAT-v4, & Spiking Photonic Soliton Bus numerical kernels.
//!
//! Mirrors the Lean 4 theorems in `Signals.SolitonBus` (`lhat_v3_v4_spiking_photonic_soliton_bus_identities`).

/// Volumetric raw/usable capacity scaling across `LHAT-v1..v4` (`30 -> 60 -> 120 -> 240` Bragg layers).
pub fn lhat_generation_capacity_tb(c_base: f64, m_depth: f64, m_0: f64) -> f64 {
    c_base * (m_depth / m_0)
}

/// Effective `BF16`-equivalent model capacity under compression `rho_comp` (`10x` Base-3) and sparsity `s_sparse`.
pub fn lhat_effective_bf16_capacity_tb(c_usable: f64, rho_comp: f64, s_sparse: f64) -> f64 {
    (c_usable * rho_comp) / (1.0 - s_sparse)
}

/// Two-stage cascaded phase-sensitive `SHG-OPA` power gain `exp(2*r1 + 2*r2)`.
pub fn lhat_cascaded_shg_opa_gain(r1: f64, r2: f64) -> f64 {
    (2.0 * r1 + 2.0 * r2).exp()
}

/// Photonic Saturable Absorber (`SA`) nonlinear transmission `1 - alpha_ns - q0 / (1 + i_pulse / i_sat)`.
pub fn photonic_sa_transmission(alpha_ns: f64, q0: f64, i_pulse: f64, i_sat: f64) -> f64 {
    1.0 - alpha_ns - q0 / (1.0 + i_pulse / i_sat)
}

/// Resonant Tunneling Diode (`RTD`) / Negative Differential Resistance (`NDR`) effective conductance.
pub fn rtd_ndr_effective_conductance(g_pos: f64, g_ndr: f64) -> f64 {
    g_pos - g_ndr
}

/// Phase-Change Material (`PCM`, e.g., `GST`/`Sb2S3`) synaptic contrast ratio `R_amorph / R_cryst`.
pub fn pcm_synaptic_contrast_ratio(r_amorph: f64, r_cryst: f64) -> f64 {
    r_amorph / r_cryst
}

/// `SpikingBrain` (`arXiv:2509.05276`) active firing fraction `1 - s_spike`.
pub fn spiking_brain_active_fraction(s_spike: f64) -> f64 {
    1.0 - s_spike
}

/// Compound `QCI-NCM-MLGRU` neuromorphic sequence energy ratio `(K / L) * m_chips_ratio`.
pub fn qci_ncm_neuromorphic_seq_energy_ratio(
    k_levels: f64,
    l_tokens: f64,
    m_chips_ratio: f64,
) -> f64 {
    (k_levels / l_tokens) * m_chips_ratio
}

/// Dicke superradiant optical spike peak power `N_emit^2 * P_1`.
pub fn dicke_superradiant_spike_power(n_emit: f64, p_single: f64) -> f64 {
    n_emit * n_emit * p_single
}

/// `QFIM`-weighted Cayley / natural-gradient steering step `(eta * grad) / (4 * g_fs)`.
pub fn qfim_weighted_steering_step(eta: f64, grad: f64, g_fs: f64) -> f64 {
    (eta * grad) / (4.0 * g_fs)
}

/// Supercontinuum `WDM` channel count across bandwidth `bw_thz` at channel spacing `ch_spacing_ghz`.
pub fn supercontinuum_wdm_channels(bw_thz: f64, ch_spacing_ghz: f64) -> usize {
    ((bw_thz * 1000.0) / ch_spacing_ghz).floor() as usize
}

/// Conservative reversible 3-bit `Fredkin` (`CSWAP`) soliton-collision gate:
/// when `c` is true, swaps `(a, b)` -> `(b, a)`; otherwise passes `(a, b)` unchanged.
pub fn fredkin_map(c: bool, a: bool, b: bool) -> (bool, bool, bool) {
    if c {
        (c, b, a)
    } else {
        (c, a, b)
    }
}

/// Classical 1-bit full adder `(sum, carry)` built from `NAND`-derived `XOR`/`AND`/`OR`.
pub fn soliton_full_adder(a: bool, b: bool, cin: bool) -> (bool, bool) {
    let axorb = a ^ b;
    let sum = axorb ^ cin;
    let carry = (a && b) || (cin && axorb);
    (sum, carry)
}

/// All-optical Leaky Integrate-and-Fire (`LIF`) membrane step (`CROW` + `SA` + `VACNT` reset),
/// requiring zero silicon CMOS `O-E-O` conversion. Returns `(v_next, spiked)`.
pub fn all_optical_lif_step(v_prev: f64, f_leak: f64, i_in: f64, v_th: f64) -> (f64, bool) {
    let v_mem = f_leak * v_prev + i_in;
    if v_mem >= v_th {
        (0.0, true)
    } else {
        (v_mem, false)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lhat_v3_v4_and_spiking_bus_check_figures() {
        assert!((lhat_generation_capacity_tb(480.0, 120.0, 30.0) - 1920.0).abs() < 1e-12);
        assert!((lhat_generation_capacity_tb(480.0, 240.0, 30.0) - 3840.0).abs() < 1e-12);
        assert!((lhat_generation_capacity_tb(480.0, 480.0, 30.0) - 7680.0).abs() < 1e-12);
        let eff_tb = lhat_effective_bf16_capacity_tb(1920.0, 10.0, 0.6915);
        assert!(eff_tb > 62_000.0);
        let eff_v5_tb = lhat_effective_bf16_capacity_tb(7680.0, 10.0, 0.6915);
        assert!(eff_v5_tb > 248_000.0);
        let r = 4.0_f64.ln() / 2.0;
        assert!((lhat_cascaded_shg_opa_gain(r, r) - 16.0).abs() < 1e-12);
        assert!(
            photonic_sa_transmission(0.05, 0.2, 2.0, 1.0)
                > photonic_sa_transmission(0.05, 0.2, 0.0, 1.0)
        );
        assert!(rtd_ndr_effective_conductance(0.1, 0.3) < 0.0);
        assert!((pcm_synaptic_contrast_ratio(100_000.0, 100.0) - 1000.0).abs() < 1e-12);
        assert!((spiking_brain_active_fraction(0.6915) - 0.3085).abs() < 1e-12);
        assert!((qci_ncm_neuromorphic_seq_energy_ratio(8.0, 128.0, 0.8) - 0.05).abs() < 1e-12);
        assert!((dicke_superradiant_spike_power(100.0, 1.0) - 10_000.0).abs() < 1e-12);
        assert!(
            (qfim_weighted_steering_step(0.1, 2.0, 4.0 * 0.5)
                - 0.25 * qfim_weighted_steering_step(0.1, 2.0, 0.5))
            .abs()
                < 1e-12
        );
        assert_eq!(supercontinuum_wdm_channels(30.0, 50.0), 600);

        for c in [false, true] {
            for a in [false, true] {
                for b in [false, true] {
                    let (c1, a1, b1) = fredkin_map(c, a, b);
                    assert_eq!(fredkin_map(c1, a1, b1), (c, a, b));
                    assert_eq!(fredkin_map(a, b, false).2, a && b);
                    assert_eq!(fredkin_map(a, true, false).1, !a);
                }
            }
        }
        assert_eq!(soliton_full_adder(true, true, true), (true, true));
        assert_eq!(soliton_full_adder(true, true, false), (false, true));
        assert_eq!(all_optical_lif_step(0.5, 0.8, 0.1, 1.0), (0.5, false));
        assert_eq!(all_optical_lif_step(0.5, 0.8, 0.6, 1.0), (0.0, true));
    }
}
