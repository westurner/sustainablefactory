//! # Unified Resonator ($Q_0, Q_{\mathrm{eff}}, Q_L$) & Engineering ($Q_{\mathrm{plasma}}, Q_{\mathrm{eng}}$)
//! $Q$-Factor Model for Grounded Penrose / Zel'dovich Reactor Designs (`PZ-1` – `PZ-5`)
//!
//! Mirrors `Signals.PenroseZeldovichQ`.

use std::f64::consts::PI;

/// Quantitative resonator ($Q_0, Q_{\mathrm{eff}}, Q_L$) & engineering ($Q_{\mathrm{plasma}}, Q_{\mathrm{eng}}$)
/// $Q$-factor row for one `PZ-1`..`PZ-5` design.
#[derive(Debug, Clone)]
pub struct DesignQFactorRow {
    pub design_id: &'static str,
    pub design_name: &'static str,
    pub q0_unloaded: f64,
    pub rind_over_rloss: f64,
    pub r_load_matched_ohm: f64,
    pub eta_elec_matched: f64,
    pub q_eff_or_loaded: f64,
    pub superradiant_active: bool,
    pub q_plasma: f64,
    pub eta_grid: f64,
    pub q_engineering: f64,
}

/// Compute unified resonator & engineering $Q$-factors across all 6 grounded `PZ-1`..`PZ-5` designs,
/// enforcing exact Zel'dovich steady-state load matching $R_{\mathrm{load}} = |R_{\mathrm{ind}}| - R_{\mathrm{loss}}$
/// (`PZ-CF-03`) for all self-excited extraction designs ($|R_{\mathrm{ind}}| > R_{\mathrm{loss}}$).
pub fn compute_pz_design_q_factors() -> Vec<DesignQFactorRow> {
    // (id, name, omega_rad_s, L_H, R_loss_Ohm, R0_Ohm, m, Omega_rot_rad_s, Q_plasma, eta_grid)
    let specs: [(&str, &str, f64, f64, f64, f64, f64, f64, f64, f64); 6] = [
        ("PZ-1", "Benchtop Spinning Conductor + Helical OAM Coil", 2.0 * PI * 50.0, 0.08, 0.20, 0.12, 2.0, 2.0 * PI * 45.0, 0.0, 0.80),
        ("PZ-2", "Closed-Loop Ionized Helical Argon MHD + 3D Halbach", 2.0 * PI * 5.0e3, 2.0e-3, 0.15, 0.25, 2.0, 2.0 * PI * 5.0e3, 0.0, 0.65),
        ("PZ-3a", "3D FRC Fusion (D-T) + Helical OAM n=2 Damper", 2.0 * PI * 50.0e3, 1.5e-3, 0.12, 0.30, 2.0, 2.0 * PI * 45.0e3, 10.0, 0.8635),
        ("PZ-3b", "3D FRC Fusion (Non-Thermal p-B11) + Helical OAM", 2.0 * PI * 80.0e3, 1.2e-3, 0.10, 0.28, 2.0, 2.0 * PI * 75.0e3, 2.5, 0.8635),
        ("PZ-4", "3D Wakefield Vortex (p-B11) + ENZ Driver", 2.0 * PI * 1.0e6, 5.0e-5, 0.08, 0.15, 2.0, 2.0 * PI * 8.0e5, 2.5, 0.40 * 0.8635),
        ("PZ-5", "NV-Diamond 9.36 GHz Superradiant OAM Receiver", 2.0 * PI * 9.36e9, 1.0e-7, 0.1470265, 0.05, 1.0, 2.0 * PI * 1.1e10, 0.0, 0.50),
    ];

    specs
        .iter()
        .map(|&(id, name, omega, ind_l, r_loss, r0, m, big_omega, q_plasma, eta_grid)| {
            let q0 = (omega * ind_l) / r_loss;
            let r_ind = r0 * (omega - m * big_omega) / omega;
            let ratio = r_ind / r_loss;
            let superradiant_active = r_ind < 0.0;
            // Exact Zel'dovich load-matching (PZ-CF-03):
            // If -R_ind > R_loss, set R_load = (-R_ind) - R_loss so R_loss + R_load + R_ind == 0!
            let (r_load_matched, eta_elec, q_eff_or_loaded) = if -r_ind > r_loss {
                let rl_max = -r_ind - r_loss;
                let eta_e = rl_max / (-r_ind);
                let q_l = (omega * ind_l) / (r_loss + rl_max); // == omega * L / |R_ind|
                (rl_max, eta_e, q_l)
            } else {
                let q_eff = (omega * ind_l) / (r_loss + r_ind);
                (0.0, 0.0, q_eff)
            };
            let q_eng = eta_grid * (q_plasma + 1.0) - 1.0;
            DesignQFactorRow {
                design_id: id,
                design_name: name,
                q0_unloaded: q0,
                rind_over_rloss: ratio,
                r_load_matched_ohm: r_load_matched,
                eta_elec_matched: eta_elec,
                q_eff_or_loaded,
                superradiant_active,
                q_plasma,
                eta_grid,
                q_engineering: q_eng,
            }
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_pz_design_q_factor_model_and_load_matching() {
        let rows = compute_pz_design_q_factors();
        assert_eq!(rows.len(), 6);
        // PZ-1: sub-oscillation Q_eff strictly amplified above Q0, passive Q_eng < 0
        assert!(rows[0].superradiant_active);
        assert!(rows[0].q_eff_or_loaded > rows[0].q0_unloaded);
        assert_eq!(rows[0].r_load_matched_ohm, 0.0);
        assert!(rows[0].q_engineering < 0.0);
        // PZ-2, PZ-3a, PZ-3b, PZ-4: exact matched load > 0 and 0 < eta_elec < 1, Q_L < Q0
        for r in &rows[1..5] {
            assert!(r.r_load_matched_ohm > 0.0);
            assert!(r.eta_elec_matched > 0.0 && r.eta_elec_matched < 1.0);
            assert!(r.q_eff_or_loaded < r.q0_unloaded);
        }
        assert!(rows[1].q_engineering < 0.0);
        assert!(rows[2].q_engineering > 8.0);
        assert!(rows[3].q_engineering > 2.0);
        assert!(rows[4].q_engineering > 0.2);
        // PZ-5 (NV-Diamond receiver): Q0 ~ 40,000, amplified Q_eff > Q0, passive Q_eng < 0
        assert!((rows[5].q0_unloaded - 40_000.0).abs() < 5.0);
        assert!(rows[5].q_eff_or_loaded > rows[5].q0_unloaded);
        assert!(rows[5].q_engineering < 0.0);
    }
}
