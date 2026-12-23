use serde::{Deserialize, Serialize};
use signals_numerical_adapter::grassmannian_circuit_sim::{
    MnaElement, mna_solve_dc, mna_solve_spiking_rtd_sa_node, plan_cnc_periodic_repeaters,
    run_grassmannian_circuit_sim_audit, run_integrated_3d_and_multidomain_simulators_audit,
    run_laser_holo_nanolith_audit, run_optical_amplification_devices_audit,
    run_qtt_ndm_jeffrey_audit, standard_optical_bands,
};

fn default_swirl_mode() -> String {
    "off".to_string()
}

fn default_vortex_core() -> f64 {
    0.4
}

fn default_turner_18_branch() -> String {
    "model18a".to_string()
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SimultrParams {
    pub active_simulator_id: String,
    pub v_supply: f64,
    pub r_series: f64,
    pub r_load: f64,
    pub g_pos: f64,
    pub g_ndr: f64,
    pub g_load: f64,
    pub alpha_ns: f64,
    pub q0: f64,
    pub i_pulse: f64,
    pub i_sat: f64,
    pub link_len_m: f64,
    pub alpha_db_per_m: f64,
    pub gain_per_station_db: f64,
    #[serde(default = "default_swirl_mode")]
    pub geometric_swirl_mode: String,
    #[serde(default)]
    pub geometric_swirl_scale: f64,
    #[serde(default = "default_vortex_core")]
    pub plucker_vortex_core_radius: f64,
    #[serde(default = "default_turner_18_branch")]
    pub turner_model_18_branch: String,
}

impl Default for SimultrParams {
    fn default() -> Self {
        Self {
            active_simulator_id: "A1".to_string(),
            v_supply: 5.0,
            r_series: 1000.0,
            r_load: 1000.0,
            g_pos: 0.1,
            g_ndr: 0.3,
            g_load: 1.0,
            alpha_ns: 0.05,
            q0: 0.2,
            i_pulse: 2.0,
            i_sat: 1.0,
            link_len_m: 10_000.0,
            alpha_db_per_m: 0.005,
            gain_per_station_db: 0.05,
            geometric_swirl_mode: default_swirl_mode(),
            geometric_swirl_scale: 0.0,
            plucker_vortex_core_radius: default_vortex_core(),
            turner_model_18_branch: default_turner_18_branch(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct OpticalBandDto {
    pub wavelength_nm: f64,
    pub photon_energy_ev: f64,
    pub domain: String,
    pub standard: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SimultrStepResponse {
    pub step_count: u64,
    pub active_simulator_id: String,
    pub mna_divider_vout_v: f64,
    pub rtd_sa_v_node2: f64,
    pub rtd_sa_g_eff: f64,
    pub rtd_sa_t_sa: f64,
    pub cnc_max_spacing_m: f64,
    pub cnc_station_count: usize,
    pub cnc_net_link_gain_db: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SimultrAuditResponse {
    pub hybrid_mna_divider_vout_v: f64,
    pub lhat_v5_readout_gain_balanced: f64,
    pub lhat_v5_bitmap_capacity_tb: f64,
    pub ckw_ghz_tangle: f64,
    pub ckw_w_tangle: f64,
    pub qfim_3m_closure_err: f64,
    pub semi_dirac_klein_ratio: f64,
    pub qudit_10x100_gt_2p66: bool,
    pub polariton_rabi_gap: f64,
    pub spp_skin_depth_ratio: f64,
    pub sted_linewidth_nm: f64,
    pub multi_flash_sp3_hazards: usize,
    pub plucker_lindblad_comp_4_2: f64,
    pub skyrmion_charge: f64,
    pub thermo_mag_max_temp_k: f64,
    pub fusion_3d_steps: usize,
    pub wakefield_3d_omega_p: f64,
    pub fdtd_momentum_rel_err: f64,
    pub mb_bloch_norm_max_err: f64,
    pub ptc_k_gap_count: usize,
    pub lhat_v2_recovered_eff: f64,
    pub bio_repressilator_klein_res: f64,
}

#[derive(Debug, Clone)]
pub struct SimultrEngine {
    pub params: SimultrParams,
    pub step_count: u64,
}

impl Default for SimultrEngine {
    fn default() -> Self {
        Self {
            params: SimultrParams::default(),
            step_count: 0,
        }
    }
}

impl SimultrEngine {
    pub fn set_params(&mut self, params: SimultrParams) {
        self.params = params;
    }

    pub fn step(&mut self) -> Result<SimultrStepResponse, String> {
        let p = &self.params;
        let div_sol = mna_solve_dc(
            2,
            &[
                MnaElement::VoltageSource {
                    n_pos: 1,
                    n_neg: 0,
                    v_volt: p.v_supply,
                },
                MnaElement::Resistor {
                    n1: 1,
                    n2: 2,
                    r_ohm: p.r_series,
                },
                MnaElement::Resistor {
                    n1: 2,
                    n2: 0,
                    r_ohm: p.r_load,
                },
            ],
        )?;
        let (v_node2, g_eff, t_sa) = mna_solve_spiking_rtd_sa_node(
            1.0, 1.0, p.g_pos, p.g_ndr, p.g_load, p.alpha_ns, p.q0, p.i_pulse, p.i_sat,
        )?;
        let cnc = plan_cnc_periodic_repeaters(
            p.link_len_m,
            p.alpha_db_per_m,
            p.gain_per_station_db,
        )?;
        self.step_count += 1;
        Ok(SimultrStepResponse {
            step_count: self.step_count,
            active_simulator_id: p.active_simulator_id.clone(),
            mna_divider_vout_v: div_sol[1],
            rtd_sa_v_node2: v_node2,
            rtd_sa_g_eff: g_eff,
            rtd_sa_t_sa: t_sa,
            cnc_max_spacing_m: cnc.max_spacing_m,
            cnc_station_count: cnc.station_count_ceil,
            cnc_net_link_gain_db: cnc.net_link_gain_db,
        })
    }
}

pub fn optical_bands_dto() -> Vec<OpticalBandDto> {
    standard_optical_bands()
        .into_iter()
        .map(|b| OpticalBandDto {
            wavelength_nm: b.wavelength_nm,
            photon_energy_ev: b.photon_energy_ev,
            domain: b.domain.to_string(),
            standard: b.standard.to_string(),
        })
        .collect()
}

pub fn run_unified_audit() -> Result<SimultrAuditResponse, String> {
    let h = run_grassmannian_circuit_sim_audit()?;
    let o = run_optical_amplification_devices_audit()?;
    let l = run_laser_holo_nanolith_audit();
    let q = run_qtt_ndm_jeffrey_audit();
    let s = run_integrated_3d_and_multidomain_simulators_audit();
    Ok(SimultrAuditResponse {
        hybrid_mna_divider_vout_v: h.mna_divider_vout_v,
        lhat_v5_readout_gain_balanced: h.lhat_v5_readout_gain_balanced,
        lhat_v5_bitmap_capacity_tb: h.lhat_v5_bitmap_capacity_tb,
        ckw_ghz_tangle: h.ckw_ghz_tangle,
        ckw_w_tangle: h.ckw_w_tangle,
        qfim_3m_closure_err: h.qfim_3m_closure_err,
        semi_dirac_klein_ratio: h.semi_dirac_klein_ratio,
        qudit_10x100_gt_2p66: h.qudit_10x100_gt_2p66,
        polariton_rabi_gap: o.polariton_rabi_gap,
        spp_skin_depth_ratio: o.spp_skin_depth_ratio,
        sted_linewidth_nm: l.sted_linewidth_nm,
        multi_flash_sp3_hazards: l.multi_flash_sp3_hazards,
        plucker_lindblad_comp_4_2: q.plucker_lindblad_comp_4_2,
        skyrmion_charge: q.skyrmion_charge,
        thermo_mag_max_temp_k: s.thermo_mag_max_temp_k,
        fusion_3d_steps: s.fusion_3d_steps,
        wakefield_3d_omega_p: s.wakefield_3d_omega_p,
        fdtd_momentum_rel_err: s.fdtd_momentum_rel_err,
        mb_bloch_norm_max_err: s.mb_bloch_norm_max_err,
        ptc_k_gap_count: s.ptc_k_gap_count,
        lhat_v2_recovered_eff: s.lhat_v2_recovered_eff,
        bio_repressilator_klein_res: s.bio_repressilator_klein_res,
    })
}
