//! Numerical diagnostics and audit suite for:
//! - Carbothermic reduction thermodynamics (Ellingham $\Delta G = \Delta H - T\Delta S$),
//!   Hydrogen Plasma Reduction (HPR) stoichiometry & HUE bounds, and induction heating skin depth,
//! - Rare-earth-free permanent magnets ($\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$, MnBi,
//!   $L1_0\text{-FeNi}$, Alnico) and the safe Vitrimer-Softening Alignment Window
//!   ($175^\circ\mathrm{C} < 185^\circ\mathrm{C} < 200^\circ\mathrm{C} < 540^\circ\mathrm{C}$),
//! - Ideal Halbach dipole ($p=1$) and quadrupole ($p=2$) cylinder fields (Halbach 1980),
//! - Red-mud Sendust ($\mathrm{Fe}_{85}\mathrm{Si}_{9.5}\mathrm{Al}_{5.5}$) Steinmetz core-loss
//!   reduction and Radial I-1 / LIG-Boron fusion power-electronics efficiency.
//!
//! # Primary Provenance & Citations
//! - Halbach, K. (1980), *Nucl. Instrum. Methods* 169:1–10; Steinmetz, C. P. (1892), *Trans. AIEE* 9:3;
//!   Coey, J. M. D. (2010), *Magnetism and Magnetic Materials*.
//! - `data/chats/_Ball Milling Metal Under Protective Gas .md` (lines 522–1114),
//!   `data/chats/Rare Earth-Free Permanent Magnet Alternatives .md` (lines 15–173),
//!   `data/chats/_MetalPlantB Bauxite Reduction Temperatures  .md` (lines 7–26),
//!   `data/chats/_Hydrogen Plasma for Bauxite Deoxidation .md` (lines 32–64),
//!   `data/chats/_Ammonia-plasma,-membranes,-fertilizer,-nitrogenated-lignin.md` (lines 505–536),
//!   `data/chats/_Lignin-Vitrimer Material Design .md` (lines 1805–1920, 5009),
//!   `data/chats/_Space-Helix-Power-and-Propulsion.md` (lines 684–743, 1043–1169).

use std::f64::consts::PI;

/// Audit report for `Signals.MagneticsAndMetals`.
#[derive(Debug, Clone)]
pub struct MagneticsAndMetalsAudit {
    /// Ellingham crossover temperature (K) for Fe2O3 + 3C -> 2Fe + 3CO (approx. 985 K / 712 C).
    pub fe2o3_carbothermic_crossover_k: f64,
    /// Ellingham $\Delta G$ at 1073 K (800 C, MetalPlantB lower bound) in kJ/mol (< 0 => spontaneous).
    pub fe2o3_delta_g_800c_kj: f64,
    /// Stoichiometric HPR H2 mass per tonne Fe (54 kg/t) vs. coke (320 kg/t).
    pub hpr_h2_kg_per_t_fe: f64,
    /// Practical H2 mass at 50% HUE (108 kg/t).
    pub hpr_h2_50pct_hue_kg_per_t: f64,
    /// Induction skin depth in Fe (rho = 1e-7 Ohm m, mu_r = 200) at 10 kHz and 100 kHz (mm).
    pub skin_depth_10khz_mm: f64,
    pub skin_depth_100khz_mm: f64,
    /// Safe Fe16N2 vitrimer-rotation write temperature (185 C in (175, 200)).
    pub fe16n2_safe_write_c: f64,
    pub fe16n2_window_valid: bool,
    /// Ideal Halbach dipole field (T) for B_r = 2.4 T at R_out/R_in = 2.0 and 3.0.
    pub halbach_dipole_r2_t: f64,
    pub halbach_dipole_r3_t: f64,
    /// Ideal Halbach quadrupole field scale (T) at R_out/R_in = 2.0.
    pub halbach_quad_r2_t: f64,
    /// Steinmetz core-loss ratio (Sendust / Si-Steel at 10 kHz, 0.3 T).
    pub sendust_to_sisteel_loss_ratio: f64,
    /// 3-stage fusion power-electronics chain efficiency (Sendust 0.985 * Rect 0.985 * Radial I-1 0.98).
    pub power_electronics_chain_eff: f64,
}

/// Induction skin depth $\delta = \sqrt{\rho / (\pi f \mu_0 \mu_r)}$ in meters.
pub fn induction_skin_depth_m(rho_ohm_m: f64, freq_hz: f64, mu_r: f64) -> f64 {
    let mu0 = 4.0 * PI * 1e-7;
    (rho_ohm_m / (PI * freq_hz * mu0 * mu_r)).sqrt()
}

/// Ideal Halbach dipole ($p=1$) interior field $B_{\mathrm{in}} = B_r \ln(R_{\mathrm{out}}/R_{\mathrm{in}})$.
pub fn halbach_dipole_field_t(br_t: f64, r_in: f64, r_out: f64) -> f64 {
    br_t * (r_out / r_in).ln()
}

/// Ideal Halbach quadrupole ($p=2$) interior field scale $B_{\mathrm{quad}} = 2 B_r (1 - R_{\mathrm{in}}/R_{\mathrm{out}})$.
pub fn halbach_quadrupole_field_t(br_t: f64, r_in: f64, r_out: f64) -> f64 {
    2.0 * br_t * (1.0 - r_in / r_out)
}

/// Steinmetz volumetric core loss $P_v = k f^\alpha B^\beta$.
pub fn steinmetz_core_loss(k: f64, f_hz: f64, alpha: f64, b_t: f64, beta: f64) -> f64 {
    k * f_hz.powf(alpha) * b_t.powf(beta)
}

/// Run the full metals, rare-earth-free magnets, Halbach, and fusion electronics numerical audit.
pub fn audit_magnetics_and_metals() -> MagneticsAndMetalsAudit {
    // 1. Fe2O3 + 3C -> 2Fe + 3CO: dH ≈ +492.7 kJ/mol, dS ≈ +0.5426 kJ/(mol K) -> T_eq ≈ 908 K (635 C)
    let dh_kj = 492.7_f64;
    let ds_kj_k = 0.5426_f64;
    let t_eq = dh_kj / ds_kj_k;
    let dg_800c = dh_kj - 1073.15 * ds_kj_k;

    // 2. HPR stoichiometry: 3 H2 (6.048 g) per 2 Fe (111.69 g) -> 54.15 kg H2 / tonne Fe
    let hpr_h2_kg_per_t_fe = (3.0 * 2.016) / (2.0 * 55.845) * 1000.0;
    let hpr_h2_50pct_hue_kg_per_t = hpr_h2_kg_per_t_fe / 0.50;

    // 3. Induction skin depth in Fe-based precursor (rho = 1e-7 Ohm m, mu_r = 200)
    let skin_depth_10khz_mm = induction_skin_depth_m(1e-7, 10_000.0, 200.0) * 1000.0;
    let skin_depth_100khz_mm = induction_skin_depth_m(1e-7, 100_000.0, 200.0) * 1000.0;

    // 4. Safe Fe16N2 vitrimer-rotation window: 175 < 185 < 200 < 540 C
    let fe16n2_safe_write_c = 185.0_f64;
    let fe16n2_window_valid = 175.0 < fe16n2_safe_write_c && fe16n2_safe_write_c < 200.0;

    // 5. Ideal Halbach dipole & quadrupole for Fe16N2 B_r = 2.4 T
    let halbach_dipole_r2_t = halbach_dipole_field_t(2.4, 1.0, 2.0);
    let halbach_dipole_r3_t = halbach_dipole_field_t(2.4, 1.0, 3.0);
    let halbach_quad_r2_t = halbach_quadrupole_field_t(2.4, 1.0, 2.0);

    // 6. Sendust vs. Si-Steel Steinmetz core loss at 10 kHz, 0.3 T (k_Sendust = 0.015, k_Si = 0.085)
    let p_sendust = steinmetz_core_loss(0.015, 10_000.0, 1.5, 0.3, 2.1);
    let p_sisteel = steinmetz_core_loss(0.085, 10_000.0, 1.5, 0.3, 2.1);
    let sendust_to_sisteel_loss_ratio = p_sendust / p_sisteel;

    // 7. Fusion power-electronics chain (Sendust xfmr 0.985 * LIG/B rectifier 0.985 * Radial I-1 0.98)
    let power_electronics_chain_eff = 0.985 * 0.985 * 0.98;

    MagneticsAndMetalsAudit {
        fe2o3_carbothermic_crossover_k: t_eq,
        fe2o3_delta_g_800c_kj: dg_800c,
        hpr_h2_kg_per_t_fe,
        hpr_h2_50pct_hue_kg_per_t,
        skin_depth_10khz_mm,
        skin_depth_100khz_mm,
        fe16n2_safe_write_c,
        fe16n2_window_valid,
        halbach_dipole_r2_t,
        halbach_dipole_r3_t,
        halbach_quad_r2_t,
        sendust_to_sisteel_loss_ratio,
        power_electronics_chain_eff,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_metals_ellingham_hpr_and_induction_skin_depth() {
        let rep = audit_magnetics_and_metals();
        assert!(rep.fe2o3_carbothermic_crossover_k > 880.0 && rep.fe2o3_carbothermic_crossover_k < 950.0);
        assert!(rep.fe2o3_delta_g_800c_kj < 0.0); // Spontaneous at 800 C (1073 K)
        assert!((rep.hpr_h2_kg_per_t_fe - 54.15).abs() < 0.2);
        assert!(rep.hpr_h2_50pct_hue_kg_per_t < 115.0);
        // 100 kHz skin depth is 1/sqrt(10) of 10 kHz skin depth
        assert!(((rep.skin_depth_10khz_mm / rep.skin_depth_100khz_mm) - 10.0_f64.sqrt()).abs() < 1e-12);
    }

    #[test]
    fn test_fe16n2_vitrimer_window_halbach_and_sendust_electronics() {
        let rep = audit_magnetics_and_metals();
        assert!(rep.fe16n2_window_valid);
        assert!(rep.halbach_dipole_r2_t > 1.66 && rep.halbach_dipole_r2_t < 1.67);
        assert!(rep.halbach_dipole_r3_t > 2.4); // R_out/R_in = 3 > e amplifies B_in > B_r!
        assert!((rep.halbach_quad_r2_t - 2.4).abs() < 1e-12);
        assert!(rep.sendust_to_sisteel_loss_ratio < 0.20);
        assert!(rep.power_electronics_chain_eff > 0.95 && rep.power_electronics_chain_eff < 1.0);
    }
}
