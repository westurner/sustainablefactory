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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lhat_v3_v4_and_spiking_bus_check_figures() {
        assert!((lhat_generation_capacity_tb(480.0, 120.0, 30.0) - 1920.0).abs() < 1e-12);
        assert!((lhat_generation_capacity_tb(480.0, 240.0, 30.0) - 3840.0).abs() < 1e-12);
        let eff_tb = lhat_effective_bf16_capacity_tb(1920.0, 10.0, 0.6915);
        assert!(eff_tb > 62_000.0);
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
    }
}
