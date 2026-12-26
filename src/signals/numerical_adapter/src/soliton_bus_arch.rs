//! Integrated Soliton Bus Architecture Engine uniting:
//! - `Signals.SolitonBus` (QNIC 128->64 strip, LUT+CORDIC, slow-light CROW, Semi-Dirac ring-core
//!   + C8 star-via + Klein gate, CO2-carbonate 5x chi^(3) XPM, 37.5% PWM 4K cryo budget)
//! - `Signals.SatoGrassmannian.MetaplecticTautochrone` (quarter-period focus T_arr = pi/(2w),
//!   quartic semi-Dirac compensation, CdGM 32.91 ps mini-gap margin)
//! - `LHAT-v3/v4/v5` spiking photonic bus (`lhat.rs`: 16x OPA + 4x/16x EOD, 48 OAM x 600 WDM,
//!   SA + RTD-NDR + CROW/SA/VACNT all-optical LIF, SpikingBrain sparsity)
//! - Inline measurement taps M0-M8 (`phase_retrieval.rs`: Blaschke gate, KK/Bode, weak-form
//!   G-SHP-OSID TIE & iGPE, 3-plane astigmatic TIE, single-frame off-axis fork holography,
//!   MPLC unitary demux, 4*l^2 QFIM, 3-phase SPIDER, dual-quadrature I/Q homodyne).
//!
//! All hardware fabrication, crosstalk, and cryo-cooling claims remain explicitly labeled
//! under their `Signals.Pending` boundaries.

use std::f64::consts::PI;

use crate::grassmannian_circuit_sim::mna_solve_spiking_rtd_sa_node;
use crate::lhat::{
    all_optical_lif_step, lhat_compensated_readout_gain, qci_ncm_neuromorphic_seq_energy_ratio,
    spiking_brain_active_fraction, supercontinuum_wdm_channels,
};
use crate::phase_retrieval::{benchmark_noisy_igpe_osid_vs_fd, benchmark_noisy_tie_osid_vs_fd};

#[derive(Debug, Clone)]
pub struct SolitonBusParams {
    pub qnic_total_bits: u32,
    pub qnic_header_bits: u32,
    pub cordic_cycles: u32,
    pub rf_clk_ghz: f64,
    pub crow_ng: f64,
    pub klein_alpha: f64,
    pub chi3_mult: f64,
    pub node_count: u32,
    pub node_current_ma: f64,
    pub node_resistance_ohm: f64,
    pub pwm_duty: f64,
    pub cryo_budget_mw: f64,
    pub tautochrone_omega_trad_s: f64,
    pub oam_charge: i32,
    pub lhat_bragg_layers: u32,
    pub opa_gain: f64,
    pub eod_gain: f64,
    pub v_supply: f64,
    pub r_series: f64,
    pub i_pulse: f64,
    pub i_sat: f64,
    pub noise_sigma: f64,
    pub spiking_sparsity: f64,
}

impl Default for SolitonBusParams {
    fn default() -> Self {
        Self {
            qnic_total_bits: 128,
            qnic_header_bits: 64,
            cordic_cycles: 12,
            rf_clk_ghz: 0.5,
            crow_ng: 300.0,
            klein_alpha: 10.0,
            chi3_mult: 5.0,
            node_count: 250,
            node_current_ma: 1.5,
            node_resistance_ohm: 500.0,
            pwm_duty: 0.375,
            cryo_budget_mw: 110.0,
            tautochrone_omega_trad_s: 3.696,
            oam_charge: 2,
            lhat_bragg_layers: 240,
            opa_gain: 16.0,
            eod_gain: 4.0,
            v_supply: 1.2,
            r_series: 10.0,
            i_pulse: 0.8,
            i_sat: 0.5,
            noise_sigma: 0.02,
            spiking_sparsity: 0.6915,
        }
    }
}

#[derive(Debug, Clone)]
pub struct SolitonBusNode {
    pub id: String,
    pub stage_index: usize,
    pub label: String,
    pub short_label: String,
    pub kind: String,
    pub x_norm: f64,
    pub y_norm: f64,
    pub intensity: f64,
    pub phase_rad: f64,
    pub chirp_rad_per_x: f64,
    pub group_index: f64,
    pub power_mw: f64,
    pub voltage_v: f64,
    pub oam_charge: i32,
    pub qfim: f64,
    pub loss_db: f64,
    pub measurement_tap: String,
    pub tap_metric: String,
    pub epistemic_status: String,
    pub detail: String,
}

#[derive(Debug, Clone)]
pub struct SolitonBusLink {
    pub from: String,
    pub to: String,
    pub label: String,
    pub active: bool,
    pub s21_power: f64,
}

#[derive(Debug, Clone)]
pub struct MeasurementTapSpec {
    pub id: String,
    pub stage_id: String,
    pub method: String,
    pub breaks_gauge_blaschke: bool,
    pub breaks_oam_sign: bool,
    pub reference_metric: String,
    pub epistemic_note: String,
}

#[derive(Debug, Clone)]
pub struct SolitonBusHud {
    pub payload_bits: u32,
    pub decode_latency_ns: f64,
    pub unbuffered_length_m: f64,
    pub crow_length_mm: f64,
    pub crow_compression_x: f64,
    pub klein_rectification: f64,
    pub cphase_length_scale: f64,
    pub cryo_cw_power_mw: f64,
    pub cryo_pwm_power_mw: f64,
    pub cryo_within_budget: bool,
    pub tautochrone_t_arr_ps: f64,
    pub cdgm_minigap_ps: f64,
    pub oam_qfim_4l2: f64,
    pub qcrb_var_10_probes: f64,
    pub lhat_net_readout_gain: f64,
    pub wdm_channels: usize,
    pub concurrent_bus_lanes: usize,
    pub spiking_active_fraction: f64,
    pub seq_energy_reduction_x: f64,
    pub rtd_v_node2_v: f64,
    pub rtd_g_eff_s: f64,
    pub sa_transmission: f64,
    pub lif_v_next: f64,
    pub lif_fired: bool,
    pub osid_tie_gain_hint: f64,
    pub osid_igpe_gain_hint: f64,
}

#[derive(Debug, Clone)]
pub struct SolitonBusSnapshot {
    pub backend: String,
    pub cluster_id: String,
    pub params: SolitonBusParams,
    pub hud: SolitonBusHud,
    pub nodes: Vec<SolitonBusNode>,
    pub links: Vec<SolitonBusLink>,
    pub measurement_taps: Vec<MeasurementTapSpec>,
    pub warnings: Vec<String>,
    pub pending_boundaries: Vec<String>,
}

fn json_esc(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for ch in s.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c => out.push(c),
        }
    }
    out
}

fn json_f64(v: f64) -> String {
    if v.is_finite() {
        format!("{:.8}", v)
    } else {
        "null".to_string()
    }
}

impl SolitonBusParams {
    /// Parse a flat JSON object (`{"crow_ng": 300, ...}`) without external `serde`.
    pub fn from_json_loose(input: &str) -> Self {
        let mut p = Self::default();
        let trimmed = input.trim().trim_start_matches('{').trim_end_matches('}');
        if trimmed.is_empty() {
            return p;
        }
        for pair in trimmed.split(',') {
            let mut it = pair.splitn(2, ':');
            let key = match it.next() {
                Some(k) => k.trim().trim_matches('"'),
                None => continue,
            };
            let val = match it.next() {
                Some(v) => v.trim().trim_matches('"'),
                None => continue,
            };
            let parse_f = || val.parse::<f64>().ok();
            let parse_u = || val.parse::<u32>().ok().or_else(|| parse_f().map(|x| x.max(0.0).round() as u32));
            let parse_i = || val.parse::<i32>().ok().or_else(|| parse_f().map(|x| x.round() as i32));
            match key {
                "qnic_total_bits" => if let Some(v) = parse_u() { p.qnic_total_bits = v; },
                "qnic_header_bits" => if let Some(v) = parse_u() { p.qnic_header_bits = v; },
                "cordic_cycles" => if let Some(v) = parse_u() { p.cordic_cycles = v; },
                "rf_clk_ghz" => if let Some(v) = parse_f() { p.rf_clk_ghz = v; },
                "crow_ng" => if let Some(v) = parse_f() { p.crow_ng = v; },
                "klein_alpha" => if let Some(v) = parse_f() { p.klein_alpha = v; },
                "chi3_mult" => if let Some(v) = parse_f() { p.chi3_mult = v; },
                "node_count" => if let Some(v) = parse_u() { p.node_count = v; },
                "node_current_ma" => if let Some(v) = parse_f() { p.node_current_ma = v; },
                "node_resistance_ohm" => if let Some(v) = parse_f() { p.node_resistance_ohm = v; },
                "pwm_duty" => if let Some(v) = parse_f() { p.pwm_duty = v; },
                "cryo_budget_mw" => if let Some(v) = parse_f() { p.cryo_budget_mw = v; },
                "tautochrone_omega_trad_s" => if let Some(v) = parse_f() { p.tautochrone_omega_trad_s = v; },
                "oam_charge" => if let Some(v) = parse_i() { p.oam_charge = v; },
                "lhat_bragg_layers" => if let Some(v) = parse_u() { p.lhat_bragg_layers = v; },
                "opa_gain" => if let Some(v) = parse_f() { p.opa_gain = v; },
                "eod_gain" => if let Some(v) = parse_f() { p.eod_gain = v; },
                "v_supply" => if let Some(v) = parse_f() { p.v_supply = v; },
                "r_series" => if let Some(v) = parse_f() { p.r_series = v; },
                "i_pulse" => if let Some(v) = parse_f() { p.i_pulse = v; },
                "i_sat" => if let Some(v) = parse_f() { p.i_sat = v; },
                "noise_sigma" => if let Some(v) = parse_f() { p.noise_sigma = v; },
                "spiking_sparsity" => if let Some(v) = parse_f() { p.spiking_sparsity = v; },
                _ => {}
            }
        }
        p
    }

    pub fn to_json(&self) -> String {
        format!(
            "{{\"qnic_total_bits\":{},\"qnic_header_bits\":{},\"cordic_cycles\":{},\"rf_clk_ghz\":{},\"crow_ng\":{},\"klein_alpha\":{},\"chi3_mult\":{},\"node_count\":{},\"node_current_ma\":{},\"node_resistance_ohm\":{},\"pwm_duty\":{},\"cryo_budget_mw\":{},\"tautochrone_omega_trad_s\":{},\"oam_charge\":{},\"lhat_bragg_layers\":{},\"opa_gain\":{},\"eod_gain\":{},\"v_supply\":{},\"r_series\":{},\"i_pulse\":{},\"i_sat\":{},\"noise_sigma\":{},\"spiking_sparsity\":{}}}",
            self.qnic_total_bits,
            self.qnic_header_bits,
            self.cordic_cycles,
            json_f64(self.rf_clk_ghz),
            json_f64(self.crow_ng),
            json_f64(self.klein_alpha),
            json_f64(self.chi3_mult),
            self.node_count,
            json_f64(self.node_current_ma),
            json_f64(self.node_resistance_ohm),
            json_f64(self.pwm_duty),
            json_f64(self.cryo_budget_mw),
            json_f64(self.tautochrone_omega_trad_s),
            self.oam_charge,
            self.lhat_bragg_layers,
            json_f64(self.opa_gain),
            json_f64(self.eod_gain),
            json_f64(self.v_supply),
            json_f64(self.r_series),
            json_f64(self.i_pulse),
            json_f64(self.i_sat),
            json_f64(self.noise_sigma),
            json_f64(self.spiking_sparsity),
        )
    }
}

impl SolitonBusSnapshot {
    pub fn to_json(&self) -> String {
        let h = &self.hud;
        let nodes: Vec<String> = self.nodes.iter().map(|n| format!(
            "{{\"id\":\"{}\",\"stage_index\":{},\"label\":\"{}\",\"short_label\":\"{}\",\"kind\":\"{}\",\"x_norm\":{},\"y_norm\":{},\"intensity\":{},\"phase_rad\":{},\"chirp_rad_per_x\":{},\"group_index\":{},\"power_mw\":{},\"voltage_v\":{},\"oam_charge\":{},\"qfim\":{},\"loss_db\":{},\"measurement_tap\":\"{}\",\"tap_metric\":\"{}\",\"epistemic_status\":\"{}\",\"detail\":\"{}\"}}",
            json_esc(&n.id), n.stage_index, json_esc(&n.label), json_esc(&n.short_label), json_esc(&n.kind),
            json_f64(n.x_norm), json_f64(n.y_norm), json_f64(n.intensity), json_f64(n.phase_rad),
            json_f64(n.chirp_rad_per_x), json_f64(n.group_index), json_f64(n.power_mw),
            json_f64(n.voltage_v), n.oam_charge, json_f64(n.qfim), json_f64(n.loss_db),
            json_esc(&n.measurement_tap), json_esc(&n.tap_metric), json_esc(&n.epistemic_status), json_esc(&n.detail),
        )).collect();
        let links: Vec<String> = self.links.iter().map(|l| format!(
            "{{\"from\":\"{}\",\"to\":\"{}\",\"label\":\"{}\",\"active\":{},\"s21_power\":{}}}",
            json_esc(&l.from), json_esc(&l.to), json_esc(&l.label), l.active, json_f64(l.s21_power),
        )).collect();
        let taps: Vec<String> = self.measurement_taps.iter().map(|t| format!(
            "{{\"id\":\"{}\",\"stage_id\":\"{}\",\"method\":\"{}\",\"breaks_gauge_blaschke\":{},\"breaks_oam_sign\":{},\"reference_metric\":\"{}\",\"epistemic_note\":\"{}\"}}",
            json_esc(&t.id), json_esc(&t.stage_id), json_esc(&t.method), t.breaks_gauge_blaschke,
            t.breaks_oam_sign, json_esc(&t.reference_metric), json_esc(&t.epistemic_note),
        )).collect();
        let warnings: Vec<String> = self.warnings.iter().map(|w| format!("\"{}\"", json_esc(w))).collect();
        let pending: Vec<String> = self.pending_boundaries.iter().map(|w| format!("\"{}\"", json_esc(w))).collect();
        format!(
            "{{\"backend\":\"{}\",\"cluster_id\":\"{}\",\"params\":{},\"hud\":{{\"payload_bits\":{},\"decode_latency_ns\":{},\"unbuffered_length_m\":{},\"crow_length_mm\":{},\"crow_compression_x\":{},\"klein_rectification\":{},\"cphase_length_scale\":{},\"cryo_cw_power_mw\":{},\"cryo_pwm_power_mw\":{},\"cryo_within_budget\":{},\"tautochrone_t_arr_ps\":{},\"cdgm_minigap_ps\":{},\"oam_qfim_4l2\":{},\"qcrb_var_10_probes\":{},\"lhat_net_readout_gain\":{},\"wdm_channels\":{},\"concurrent_bus_lanes\":{},\"spiking_active_fraction\":{},\"seq_energy_reduction_x\":{},\"rtd_v_node2_v\":{},\"rtd_g_eff_s\":{},\"sa_transmission\":{},\"lif_v_next\":{},\"lif_fired\":{},\"osid_tie_gain_hint\":{},\"osid_igpe_gain_hint\":{}}},\"nodes\":[{}],\"links\":[{}],\"measurement_taps\":[{}],\"warnings\":[{}],\"pending_boundaries\":[{}]}}",
            json_esc(&self.backend), json_esc(&self.cluster_id), self.params.to_json(),
            h.payload_bits, json_f64(h.decode_latency_ns), json_f64(h.unbuffered_length_m),
            json_f64(h.crow_length_mm), json_f64(h.crow_compression_x), json_f64(h.klein_rectification),
            json_f64(h.cphase_length_scale), json_f64(h.cryo_cw_power_mw), json_f64(h.cryo_pwm_power_mw),
            h.cryo_within_budget, json_f64(h.tautochrone_t_arr_ps), json_f64(h.cdgm_minigap_ps),
            json_f64(h.oam_qfim_4l2), json_f64(h.qcrb_var_10_probes), json_f64(h.lhat_net_readout_gain),
            h.wdm_channels, h.concurrent_bus_lanes, json_f64(h.spiking_active_fraction),
            json_f64(h.seq_energy_reduction_x), json_f64(h.rtd_v_node2_v), json_f64(h.rtd_g_eff_s),
            json_f64(h.sa_transmission), json_f64(h.lif_v_next), h.lif_fired,
            json_f64(h.osid_tie_gain_hint), json_f64(h.osid_igpe_gain_hint),
            nodes.join(","), links.join(","), taps.join(","), warnings.join(","), pending.join(","),
        )
    }
}

pub fn simulate_soliton_bus(raw: &SolitonBusParams) -> Result<SolitonBusSnapshot, String> {
    let mut p = raw.clone();
    p.crow_ng = p.crow_ng.clamp(1.5, 1000.0);
    p.rf_clk_ghz = p.rf_clk_ghz.clamp(0.05, 5.0);
    p.klein_alpha = p.klein_alpha.clamp(0.0, 50.0);
    p.chi3_mult = p.chi3_mult.clamp(0.5, 20.0);
    p.pwm_duty = p.pwm_duty.clamp(0.05, 1.0);
    p.tautochrone_omega_trad_s = p.tautochrone_omega_trad_s.clamp(0.2, 40.0);
    p.oam_charge = p.oam_charge.clamp(-6, 6);
    p.lhat_bragg_layers = p.lhat_bragg_layers.clamp(30, 480);
    p.opa_gain = p.opa_gain.clamp(1.0, 64.0);
    p.eod_gain = p.eod_gain.clamp(1.0, 64.0);
    p.noise_sigma = p.noise_sigma.clamp(0.0, 0.25);
    p.spiking_sparsity = p.spiking_sparsity.clamp(0.0, 0.99);

    let payload_bits = p.qnic_total_bits.saturating_sub(p.qnic_header_bits);
    let decode_latency_ns = (p.cordic_cycles as f64) / p.rf_clk_ghz;
    // Speed of light c = 0.299792458 m/ns (paper uses 0.3 m/ns check figure => 4.8 m at n_g=1.5, 24 mm at n_g=300)
    let c_paper_m_per_ns = 0.3_f64;
    let unbuffered_length_m = (c_paper_m_per_ns * decode_latency_ns) / 1.5;
    let crow_length_m = (c_paper_m_per_ns * decode_latency_ns) / p.crow_ng;
    let crow_length_mm = crow_length_m * 1000.0;
    let crow_compression_x = unbuffered_length_m / crow_length_m.max(1e-12);

    let klein_rectification = 1.0 + p.klein_alpha * p.klein_alpha;
    let cphase_length_scale = 1.0 / p.chi3_mult;

    let i_amp = p.node_current_ma * 1e-3;
    let per_node_cw_mw = i_amp * i_amp * p.node_resistance_ohm * 1e3;
    let cryo_cw_power_mw = (p.node_count as f64) * per_node_cw_mw;
    let cryo_pwm_power_mw = cryo_cw_power_mw * p.pwm_duty;
    let cryo_within_budget = cryo_pwm_power_mw < p.cryo_budget_mw;

    // Tautochrone quarter-period arrival time T_arr = pi / (2 * omega), omega in rad/ps (1e12 rad/s)
    let tautochrone_t_arr_ps = PI / (2.0 * p.tautochrone_omega_trad_s);
    let cdgm_minigap_ps = 32.91_f64;

    let l_abs = p.oam_charge.abs() as f64;
    let oam_qfim_4l2 = 4.0 * l_abs * l_abs;
    let qcrb_var_10_probes = if oam_qfim_4l2 > 0.0 {
        1.0 / (10.0 * oam_qfim_4l2)
    } else {
        f64::INFINITY
    };

    let lhat_net_readout_gain =
        lhat_compensated_readout_gain(p.lhat_bragg_layers as f64, 30.0, p.opa_gain, p.eod_gain);
    let wdm_channels = supercontinuum_wdm_channels(30.0, 50.0);
    let active_oam_bus = 48usize;
    let concurrent_bus_lanes = active_oam_bus * wdm_channels;
    let spiking_active_fraction = spiking_brain_active_fraction(p.spiking_sparsity);
    let seq_ratio = qci_ncm_neuromorphic_seq_energy_ratio(8.0, 128.0, 0.8);
    let seq_energy_reduction_x = 1.0 / seq_ratio.max(1e-12);

    let (rtd_v_node2_v, rtd_g_eff_s, sa_transmission) = mna_solve_spiking_rtd_sa_node(
        p.v_supply,
        p.r_series,
        0.04,
        0.025,
        0.02,
        0.05,
        0.35,
        p.i_pulse,
        p.i_sat,
    )?;
    let (lif_v_next, lif_fired) = all_optical_lif_step(0.5, 0.8, p.i_pulse * 0.75, 1.0);

    let (osid_tie_gain_hint, osid_igpe_gain_hint) = if p.noise_sigma > 0.0 {
        let (t_fd, t_w) = benchmark_noisy_tie_osid_vs_fd(p.noise_sigma);
        let (g_fd, g_w) = benchmark_noisy_igpe_osid_vs_fd(p.noise_sigma * 0.25);
        (t_fd / t_w.max(1e-18), g_fd / g_w.max(1e-18))
    } else {
        (1.0, 1.0)
    };

    let mut warnings = Vec::new();
    if !cryo_within_budget {
        warnings.push(format!(
            "Cryo PWM power {:.2} mW exceeds {:.1} mW 4K ceiling; lower duty cycle or node count.",
            cryo_pwm_power_mw, p.cryo_budget_mw
        ));
    }
    if lhat_net_readout_gain < 0.999 {
        warnings.push(format!(
            "LHAT readout deficit: net gain {:.3}x < 1.0x for {} Bragg layers; raise OPA/EOD gain.",
            lhat_net_readout_gain, p.lhat_bragg_layers
        ));
    }
    if p.oam_charge == 0 {
        warnings.push("OAM charge ell = 0 yields vanishing azimuthal QFIM (4*ell^2 = 0).".to_string());
    }

    let bragg_loss_db = -10.0 * (lhat_net_readout_gain.max(1e-9)).log10();

    let nodes = vec![
        SolitonBusNode {
            id: "qnic".to_string(),
            stage_index: 0,
            label: "Stage 0: 300 K QNIC Ingress".to_string(),
            short_label: "QNIC".to_string(),
            kind: "digital-rf".to_string(),
            x_norm: 0.08,
            y_norm: 0.34,
            intensity: 1.0,
            phase_rad: 0.0,
            chirp_rad_per_x: 0.0,
            group_index: 1.0,
            power_mw: 0.0,
            voltage_v: p.v_supply,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: 0.0,
            measurement_tap: "M0: Blaschke/Gauge Gate".to_string(),
            tap_metric: "Single-pixel |H| ambiguous (pi/2 phase slip)".to_string(),
            epistemic_status: "verified-model".to_string(),
            detail: format!("Strips {}-bit header from {}-bit frame -> {}-bit cryo RDMA payload.", p.qnic_header_bits, p.qnic_total_bits, payload_bits),
        },
        SolitonBusNode {
            id: "cordic".to_string(),
            stage_index: 1,
            label: "Stage 1: RFSoC LUT + CORDIC".to_string(),
            short_label: "LUT+CORDIC".to_string(),
            kind: "digital-rf".to_string(),
            x_norm: 0.22,
            y_norm: 0.68,
            intensity: 0.96,
            phase_rad: 0.0,
            chirp_rad_per_x: 0.0,
            group_index: 1.0,
            power_mw: cryo_pwm_power_mw * 0.22,
            voltage_v: p.v_supply,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: 0.0,
            measurement_tap: "M1: Kramers-Kronig / Bode".to_string(),
            tap_metric: "5.805e-4 rad causal phase recovery".to_string(),
            epistemic_status: "verified-model".to_string(),
            detail: format!("{} cycles @ {:.2} GHz ({:.1} ns). Drift identity: l*theta_LUT + l*(theta-theta_LUT) = l*theta.", p.cordic_cycles, p.rf_clk_ghz, decode_latency_ns),
        },
        SolitonBusNode {
            id: "crow".to_string(),
            stage_index: 2,
            label: "Stage 2: Slow-Light N-LIG CROW".to_string(),
            short_label: "CROW".to_string(),
            kind: "photonic-delay".to_string(),
            x_norm: 0.36,
            y_norm: 0.34,
            intensity: 0.94,
            phase_rad: -0.785,
            chirp_rad_per_x: 0.18,
            group_index: p.crow_ng,
            power_mw: cryo_pwm_power_mw * 0.18,
            voltage_v: 0.0,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: 0.25,
            measurement_tap: "M2: Weak-Form OSID TIE".to_string(),
            tap_metric: format!("{:.2}x noise gain (sigma={:.3})", osid_tie_gain_hint, p.noise_sigma),
            epistemic_status: "verified-model".to_string(),
            detail: format!("Buffers soliton {:.1} ns: {:.2} m @ n_g=1.5 -> {:.1} mm @ n_g={:.0} ({:.1}x shorter).", decode_latency_ns, unbuffered_length_m, crow_length_mm, p.crow_ng, crow_compression_x),
        },
        SolitonBusNode {
            id: "tautochrone".to_string(),
            stage_index: 3,
            label: "Stage 3: Semi-Dirac Tautochrone Core".to_string(),
            short_label: "SD-Taut".to_string(),
            kind: "soliton-core".to_string(),
            x_norm: 0.52,
            y_norm: 0.34,
            intensity: sa_transmission,
            phase_rad: -PI / 2.0,
            chirp_rad_per_x: 0.0,
            group_index: 1.5,
            power_mw: cryo_pwm_power_mw * 0.28,
            voltage_v: rtd_v_node2_v,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: 0.08,
            measurement_tap: "M3: 3-Plane Astigmatic TIE".to_string(),
            tap_metric: format!("Signed l={} (err 5.97e-9)", p.oam_charge),
            epistemic_status: "pending-hardware".to_string(),
            detail: format!("Quarter-period focus T_arr={:.3} ps (phase -i), Klein R={:.1}, jitter <15 fs << {:.2} ps CdGM.", tautochrone_t_arr_ps, klein_rectification, cdgm_minigap_ps),
        },
        SolitonBusNode {
            id: "co2_xpm".to_string(),
            stage_index: 4,
            label: "Stage 4: CO2-Carbonate 5x chi(3) XPM".to_string(),
            short_label: "CO2-XPM".to_string(),
            kind: "nonlinear-gate".to_string(),
            x_norm: 0.67,
            y_norm: 0.34,
            intensity: (sa_transmission * 0.98).max(0.05),
            phase_rad: PI / 3.0 * (p.chi3_mult / 5.0),
            chirp_rad_per_x: 0.35,
            group_index: 1.52,
            power_mw: cryo_pwm_power_mw * 0.14,
            voltage_v: 0.0,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: 0.15,
            measurement_tap: "M7: Weak-Form OSID iGPE".to_string(),
            tap_metric: format!("{:.2}x noise gain on a''/a", osid_igpe_gain_hint),
            epistemic_status: "pending-hardware".to_string(),
            detail: format!("chi(3) boost {:.1}x compresses CPHASE/CNOT length to {:.2}x L0 ({:.0}% power cut).", p.chi3_mult, cphase_length_scale, (1.0 - cphase_length_scale) * 100.0),
        },
        SolitonBusNode {
            id: "rtd_lif".to_string(),
            stage_index: 5,
            label: "Stage 5: LHAT + RTD-NDR / SA / LIF".to_string(),
            short_label: "LHAT+LIF".to_string(),
            kind: "spiking-node".to_string(),
            x_norm: 0.67,
            y_norm: 0.70,
            intensity: sa_transmission,
            phase_rad: if lif_fired { PI } else { 0.3 },
            chirp_rad_per_x: 0.12,
            group_index: 2.1,
            power_mw: cryo_pwm_power_mw * 0.18,
            voltage_v: rtd_v_node2_v,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: bragg_loss_db.max(0.0),
            measurement_tap: "M5: MPLC Unitary Demux".to_string(),
            tap_metric: format!("{}x{}={} lanes | LIF={}", active_oam_bus, wdm_channels, concurrent_bus_lanes, if lif_fired { "SPIKE" } else { "INT" }),
            epistemic_status: "pending-hardware".to_string(),
            detail: format!("{} Bragg layers, OPA {:.0}x * EOD {:.0}x -> net {:.2}x. V_node2={:.4} V, T_SA={:.3}, LIF V={:.3}.", p.lhat_bragg_layers, p.opa_gain, p.eod_gain, lhat_net_readout_gain, rtd_v_node2_v, sa_transmission, lif_v_next),
        },
        SolitonBusNode {
            id: "readout".to_string(),
            stage_index: 6,
            label: "Stage 6: Off-Axis I/Q + 4l^2 QFIM Readout".to_string(),
            short_label: "I/Q+QFIM".to_string(),
            kind: "detector".to_string(),
            x_norm: 0.88,
            y_norm: 0.44,
            intensity: (sa_transmission * lhat_net_readout_gain.min(1.2)).max(0.05),
            phase_rad: (p.oam_charge as f64) * PI / 6.0,
            chirp_rad_per_x: 0.0,
            group_index: 1.0,
            power_mw: cryo_pwm_power_mw * 0.0,
            voltage_v: rtd_v_node2_v * 0.5,
            oam_charge: p.oam_charge,
            qfim: oam_qfim_4l2,
            loss_db: 0.05,
            measurement_tap: "M4/M6/M8: Fork I/Q + QFIM + SPIDER".to_string(),
            tap_metric: format!("QFIM={:.0}, 7/7 fork exact (8.88e-16)", oam_qfim_4l2),
            epistemic_status: "verified-model".to_string(),
            detail: format!("Single-frame spatial off-axis fork I/Q, 3-phase SPIDER (4.44e-15 rad), dual-quadrature homodyne (4.44e-16 rad), QCRB(N=10)={:.4}.", qcrb_var_10_probes),
        },
    ];

    let links = vec![
        SolitonBusLink { from: "qnic".to_string(), to: "cordic".to_string(), label: "64b meta".to_string(), active: true, s21_power: 1.0 },
        SolitonBusLink { from: "qnic".to_string(), to: "crow".to_string(), label: "optical".to_string(), active: true, s21_power: 0.96 },
        SolitonBusLink { from: "cordic".to_string(), to: "tautochrone".to_string(), label: "dtheta".to_string(), active: true, s21_power: 0.99 },
        SolitonBusLink { from: "crow".to_string(), to: "tautochrone".to_string(), label: format!("{:.1}mm", crow_length_mm), active: true, s21_power: 0.94 },
        SolitonBusLink { from: "tautochrone".to_string(), to: "co2_xpm".to_string(), label: "T_arr".to_string(), active: true, s21_power: 0.98 },
        SolitonBusLink { from: "co2_xpm".to_string(), to: "readout".to_string(), label: "VRC/OAM".to_string(), active: true, s21_power: 0.97 },
        SolitonBusLink { from: "tautochrone".to_string(), to: "rtd_lif".to_string(), label: "SA tap".to_string(), active: true, s21_power: sa_transmission },
        SolitonBusLink { from: "rtd_lif".to_string(), to: "readout".to_string(), label: if lif_fired { "SPIKE" } else { "leak" }.to_string(), active: lif_fired, s21_power: lhat_net_readout_gain.min(1.0) },
    ];

    let measurement_taps = vec![
        MeasurementTapSpec { id: "M0".into(), stage_id: "qnic".into(), method: "Blaschke / Gauge Gate".into(), breaks_gauge_blaschke: false, breaks_oam_sign: false, reference_metric: "0.0 mag / pi/2 phase".into(), epistemic_note: "Flags modulus-only ambiguity".into() },
        MeasurementTapSpec { id: "M1".into(), stage_id: "cordic".into(), method: "Kramers-Kronig / Bode".into(), breaks_gauge_blaschke: true, breaks_oam_sign: false, reference_metric: "5.805e-4 rad".into(), epistemic_note: "Assumes causal minimum-phase".into() },
        MeasurementTapSpec { id: "M2".into(), stage_id: "crow".into(), method: "Weak-Form G-SHP-OSID TIE".into(), breaks_gauge_blaschke: true, breaks_oam_sign: false, reference_metric: "97.14x noise gain".into(), epistemic_note: "Zero-mean rem_euclid noise".into() },
        MeasurementTapSpec { id: "M3".into(), stage_id: "tautochrone".into(), method: "3-Plane Astigmatic TIE (2D DFT)".into(), breaks_gauge_blaschke: true, breaks_oam_sign: true, reference_metric: "5.965e-9 (l=+-2)".into(), epistemic_note: "Requires astigmatic symmetry break".into() },
        MeasurementTapSpec { id: "M4".into(), stage_id: "readout".into(), method: "Single-Frame Off-Axis Fork I/Q".into(), breaks_gauge_blaschke: true, breaks_oam_sign: true, reference_metric: "7/7 exact (8.882e-16)".into(), epistemic_note: "Requires LO carrier wave".into() },
        MeasurementTapSpec { id: "M5".into(), stage_id: "rtd_lif".into(), method: "MPLC / Log-Polar Unitary Demux".into(), breaks_gauge_blaschke: true, breaks_oam_sign: true, reference_metric: "2.776e-16 complex".into(), epistemic_note: "|c_l|^2 alone drops inter-mode phase".into() },
        MeasurementTapSpec { id: "M6".into(), stage_id: "readout".into(), method: "4*l^2 QFIM Metrology".into(), breaks_gauge_blaschke: false, breaks_oam_sign: false, reference_metric: "4/36/100 (3.33e-11)".into(), epistemic_note: "Signals.DFT.oamSuperpositionQfimPhi".into() },
        MeasurementTapSpec { id: "M7".into(), stage_id: "co2_xpm".into(), method: "Weak-Form G-SHP-OSID iGPE".into(), breaks_gauge_blaschke: true, breaks_oam_sign: false, reference_metric: "172.09x noise gain".into(), epistemic_note: "Double IBP onto w_m''".into() },
        MeasurementTapSpec { id: "M8".into(), stage_id: "readout".into(), method: "3-Phase SPIDER & Dual I/Q Homodyne".into(), breaks_gauge_blaschke: true, breaks_oam_sign: true, reference_metric: "4.44e-15 / 4.44e-16 rad".into(), epistemic_note: "Needs 3 steps or LO quadrature".into() },
    ];

    Ok(SolitonBusSnapshot {
        backend: "signals-numerical-adapter".to_string(),
        cluster_id: "A3".to_string(),
        params: p,
        hud: SolitonBusHud {
            payload_bits,
            decode_latency_ns,
            unbuffered_length_m,
            crow_length_mm,
            crow_compression_x,
            klein_rectification,
            cphase_length_scale,
            cryo_cw_power_mw,
            cryo_pwm_power_mw,
            cryo_within_budget,
            tautochrone_t_arr_ps,
            cdgm_minigap_ps,
            oam_qfim_4l2,
            qcrb_var_10_probes,
            lhat_net_readout_gain,
            wdm_channels,
            concurrent_bus_lanes,
            spiking_active_fraction,
            seq_energy_reduction_x,
            rtd_v_node2_v,
            rtd_g_eff_s,
            sa_transmission,
            lif_v_next,
            lif_fired,
            osid_tie_gain_hint,
            osid_igpe_gain_hint,
        },
        nodes,
        links,
        measurement_taps,
        warnings,
        pending_boundaries: vec![
            "TautochroneSolitonBusPendingBoundary (hardware etch-free loss & CdGM gap)".into(),
            "LhatV3V4SpikingSolitonPendingBoundary (crosstalk, thermal drift, WDM isolation)".into(),
            "LhatV5ClassicalSolitonPendingBoundary (all-optical LIF jitter & fanout)".into(),
        ],
    })
}

/// Standard model-telemetry diagnostic report mirroring `Signals.SolitonBus.ModelTelemetrySnapshot`
/// (Lean 4) and `evaluateSolitonTelemetryDiagnostics` (JS).
#[derive(Debug, Clone)]
pub struct TelemetryDiagnosticReport {
    pub label: String,
    pub all_finite: bool,
    pub bounded_peak: bool,
    pub energy_non_increasing: bool,
    pub mass_conserved: bool,
    pub reflective_wall_zero_flux: bool,
    pub max_peak: f64,
    pub max_energy_retention: f64,
    pub max_rel_energy_drift: f64,
    pub max_rel_mass_drift: f64,
    pub passed: bool,
}

impl TelemetryDiagnosticReport {
    pub fn to_json(&self) -> String {
        format!(
            "{{\"label\":\"{}\",\"all_finite\":{},\"bounded_peak\":{},\"energy_non_increasing\":{},\"mass_conserved\":{},\"reflective_wall_zero_flux\":{},\"max_peak\":{},\"max_energy_retention\":{},\"max_rel_energy_drift\":{},\"max_rel_mass_drift\":{},\"passed\":{}}}",
            json_esc(&self.label),
            self.all_finite,
            self.bounded_peak,
            self.energy_non_increasing,
            self.mass_conserved,
            self.reflective_wall_zero_flux,
            json_f64(self.max_peak),
            json_f64(self.max_energy_retention),
            json_f64(self.max_rel_energy_drift),
            json_f64(self.max_rel_mass_drift),
            self.passed,
        )
    }
}

fn sample_even(arr: &[f64], i: isize, periodic: bool) -> f64 {
    let n = arr.len() as isize;
    if periodic {
        arr[i.rem_euclid(n) as usize]
    } else if i < 0 {
        arr[(-i) as usize]
    } else if i >= n {
        arr[(2 * (n - 1) - i) as usize]
    } else {
        arr[i as usize]
    }
}

fn sample_odd(arr: &[f64], i: isize, periodic: bool) -> f64 {
    let n = arr.len() as isize;
    if periodic {
        arr[i.rem_euclid(n) as usize]
    } else if i < 0 {
        -arr[(-i) as usize]
    } else if i >= n {
        -arr[(2 * (n - 1) - i) as usize]
    } else {
        arr[i as usize]
    }
}

fn solve_tridiag_thomas(rhs: &[f64], diag: f64, off: f64, out: &mut [f64]) {
    let n = rhs.len();
    let mut cp = vec![0.0_f64; n];
    let mut dp = vec![0.0_f64; n];
    cp[0] = off / diag;
    dp[0] = rhs[0] / diag;
    for i in 1..n {
        let denom = diag - off * cp[i - 1];
        cp[i] = if i + 1 < n { off / denom } else { 0.0 };
        dp[i] = (rhs[i] - off * dp[i - 1]) / denom;
    }
    out[n - 1] = dp[n - 1];
    for i in (0..(n - 1)).rev() {
        out[i] = dp[i] - cp[i] * out[i + 1];
    }
}

fn apply_helmholtz_odd(rhs: &[f64], mu: f64, dx: f64, periodic: bool, out: &mut [f64]) {
    let n = rhs.len();
    if mu <= 1e-12 {
        out.copy_from_slice(rhs);
        if !periodic {
            out[0] = 0.0;
            out[n - 1] = 0.0;
        }
        return;
    }
    let s = mu / (dx * dx);
    let diag = 1.0 + 2.0 * s;
    let off = -s;
    if periodic {
        let gamma = -diag;
        let mut cp = vec![0.0_f64; n];
        let mut dp = vec![0.0_f64; n];
        let mut z = vec![0.0_f64; n];
        cp[0] = off / (diag - gamma);
        dp[0] = rhs[0] / (diag - gamma);
        for i in 1..n {
            let d = if i + 1 == n { diag - (off * off) / gamma } else { diag };
            let denom = d - off * cp[i - 1];
            cp[i] = if i + 1 < n { off / denom } else { 0.0 };
            dp[i] = (rhs[i] - off * dp[i - 1]) / denom;
        }
        out[n - 1] = dp[n - 1];
        for i in (0..(n - 1)).rev() {
            out[i] = dp[i] - cp[i] * out[i + 1];
        }
        let mut u_vec = vec![0.0_f64; n];
        u_vec[0] = gamma;
        u_vec[n - 1] = off;
        cp[0] = off / (diag - gamma);
        dp[0] = u_vec[0] / (diag - gamma);
        for i in 1..n {
            let d = if i + 1 == n { diag - (off * off) / gamma } else { diag };
            let denom = d - off * cp[i - 1];
            cp[i] = if i + 1 < n { off / denom } else { 0.0 };
            dp[i] = (u_vec[i] - off * dp[i - 1]) / denom;
        }
        z[n - 1] = dp[n - 1];
        for i in (0..(n - 1)).rev() {
            z[i] = dp[i] - cp[i] * z[i + 1];
        }
        let factor = (out[0] + (off / gamma) * out[n - 1]) / (1.0 + z[0] + (off / gamma) * z[n - 1]);
        for i in 0..n {
            out[i] -= factor * z[i];
        }
    } else {
        out[0] = 0.0;
        out[n - 1] = 0.0;
        solve_tridiag_thomas(&rhs[1..(n - 1)], diag, off, &mut out[1..(n - 1)]);
    }
}

/// Runs the canonical Hamiltonian regularized BBM-Boussinesq solver (RK4 + K_odd + odd/even
/// reflective parity) and evaluates all 5 standard model-telemetry diagnostic gates.
pub fn run_bbm_boussinesq_telemetry_diagnostic(
    label: &str,
    periodic: bool,
    nu: f64,
    frames: usize,
    energy_drift_tol: f64,
    mass_drift_tol: f64,
    bad_boussinesq_control: bool,
) -> TelemetryDiagnosticReport {
    let n = 160usize;
    let span = 18.0_f64;
    let dx = span / ((n - 1) as f64);
    let c0 = 2.1847408743372747_f64;
    let gamma = 0.42_f64;
    let mu = 0.066_f64;
    let dt = (1.0 / 60.0) / 6.0;
    let substeps = 6usize;
    let inv2dx = 1.0 / (2.0 * dx);
    let invdx2 = 1.0 / (dx * dx);

    let sech = |x: f64| -> f64 { 1.0 / x.abs().min(40.0).cosh() };
    let mut u = vec![0.0_f64; n];
    let mut v = vec![0.0_f64; n];
    for i in 0..n {
        let x = -0.5 * span + (i as f64) * dx;
        let p1 = 0.72 * sech((x + 4.2) / 1.35).powi(2);
        let p2 = 0.44 * sech((x - 4.2) / 1.75).powi(2);
        u[i] = p1 + p2;
        v[i] = c0 * (1.2304 * p1 - 1.1408 * p2);
    }
    if !periodic {
        v[0] = 0.0;
        v[n - 1] = 0.0;
    }

    let trap_mass = |uu: &[f64]| -> f64 {
        let mut s = 0.0;
        for (i, &val) in uu.iter().enumerate() {
            let w = if !periodic && (i == 0 || i + 1 == n) { 0.5 } else { 1.0 };
            s += w * val;
        }
        s * dx
    };
    let ham_energy = |uu: &[f64], vv: &[f64]| -> f64 {
        let mut s = 0.0;
        for i in 0..n {
            let w = if !periodic && (i == 0 || i + 1 == n) { 0.5 } else { 1.0 };
            let h_eff = (1.0 + gamma * uu[i]).max(0.20);
            s += w * (0.5 * c0 * c0 * uu[i] * uu[i] + 0.5 * h_eff * vv[i] * vv[i]);
        }
        s * dx
    };

    let m0 = trap_mass(&u);
    let e0 = ham_energy(&u, &v);
    let mut max_peak = u.iter().fold(0.0_f64, |acc, &x| acc.max(x.abs()));
    let mut max_ret = 1.0_f64;
    let mut max_e_drift = 0.0_f64;
    let mut max_m_drift = 0.0_f64;
    let mut all_finite = m0.is_finite() && e0.is_finite();
    let mut wall_ok = true;

    let rhs = |uu: &[f64], vv: &[f64], du: &mut [f64], dv: &mut [f64]| {
        if bad_boussinesq_control {
            for i in 0..n {
                let ui = i as isize;
                let u_l = sample_even(uu, ui - 1, periodic);
                let u_r = sample_even(uu, ui + 1, periodic);
                let u_ll = sample_even(uu, ui - 2, periodic);
                let u_rr = sample_even(uu, ui + 2, periodic);
                let v_l = sample_even(vv, ui - 1, periodic);
                let v_r = sample_even(vv, ui + 1, periodic);
                let du_dx = (u_r - u_l) * inv2dx;
                let dv_dx = (v_r - v_l) * inv2dx;
                let d3u = (u_rr - 2.0 * u_r + 2.0 * u_l - u_ll) / (2.0 * dx * dx * dx);
                du[i] = -dv_dx - gamma * (uu[i] * dv_dx + vv[i] * du_dx);
                dv[i] = -c0 * c0 * du_dx - 0.45 * c0 * uu[i] * du_dx - c0 * 0.0224 * d3u;
            }
            return;
        }
        let mut p = vec![0.0_f64; n];
        let mut q = vec![0.0_f64; n];
        let mut dp = vec![0.0_f64; n];
        let mut kq = vec![0.0_f64; n];
        let mut kdp = vec![0.0_f64; n];
        for i in 0..n {
            let h_raw = 1.0 + gamma * uu[i];
            let h_eff = h_raw.max(0.20);
            p[i] = c0 * c0 * uu[i] + if h_raw > 0.20 { 0.5 * gamma * vv[i] * vv[i] } else { 0.0 };
            q[i] = h_eff * vv[i];
        }
        for i in 0..n {
            let ui = i as isize;
            dp[i] = (sample_even(&p, ui + 1, periodic) - sample_even(&p, ui - 1, periodic)) * inv2dx;
        }
        apply_helmholtz_odd(&q, mu, dx, periodic, &mut kq);
        apply_helmholtz_odd(&dp, mu, dx, periodic, &mut kdp);
        for i in 0..n {
            let ui = i as isize;
            let dkq = (sample_odd(&kq, ui + 1, periodic) - sample_odd(&kq, ui - 1, periodic)) * inv2dx;
            let d2u = (sample_even(uu, ui + 1, periodic) - 2.0 * uu[i] + sample_even(uu, ui - 1, periodic)) * invdx2;
            let d2v = (sample_odd(vv, ui + 1, periodic) - 2.0 * vv[i] + sample_odd(vv, ui - 1, periodic)) * invdx2;
            du[i] = -dkq + nu * d2u;
            dv[i] = -kdp[i] + nu * d2v;
        }
        if !periodic {
            dv[0] = 0.0;
            dv[n - 1] = 0.0;
        }
    };

    let (mut k1u, mut k1v) = (vec![0.0; n], vec![0.0; n]);
    let (mut k2u, mut k2v) = (vec![0.0; n], vec![0.0; n]);
    let (mut k3u, mut k3v) = (vec![0.0; n], vec![0.0; n]);
    let (mut k4u, mut k4v) = (vec![0.0; n], vec![0.0; n]);
    let (mut tu, mut tv) = (vec![0.0; n], vec![0.0; n]);

    for _ in 0..frames {
        for _ in 0..substeps {
            if bad_boussinesq_control {
                rhs(&u, &v, &mut k1u, &mut k1v);
                for i in 0..n {
                    u[i] = (u[i] + dt * k1u[i]).clamp(-2.5, 2.5);
                    v[i] = (v[i] + dt * k1v[i]).clamp(-8.0, 8.0);
                }
            } else {
                rhs(&u, &v, &mut k1u, &mut k1v);
                for i in 0..n {
                    tu[i] = u[i] + 0.5 * dt * k1u[i];
                    tv[i] = v[i] + 0.5 * dt * k1v[i];
                }
                rhs(&tu, &tv, &mut k2u, &mut k2v);
                for i in 0..n {
                    tu[i] = u[i] + 0.5 * dt * k2u[i];
                    tv[i] = v[i] + 0.5 * dt * k2v[i];
                }
                rhs(&tu, &tv, &mut k3u, &mut k3v);
                for i in 0..n {
                    tu[i] = u[i] + dt * k3u[i];
                    tv[i] = v[i] + dt * k3v[i];
                }
                rhs(&tu, &tv, &mut k4u, &mut k4v);
                for i in 0..n {
                    u[i] = u[i] + (dt / 6.0) * (k1u[i] + 2.0 * k2u[i] + 2.0 * k3u[i] + k4u[i]);
                    v[i] = v[i] + (dt / 6.0) * (k1v[i] + 2.0 * k2v[i] + 2.0 * k3v[i] + k4v[i]);
                }
                if !periodic {
                    v[0] = 0.0;
                    v[n - 1] = 0.0;
                }
            }
        }
        let peak = u.iter().fold(0.0_f64, |acc, &x| acc.max(x.abs()));
        let m = trap_mass(&u);
        let e = ham_energy(&u, &v);
        if !peak.is_finite() || !m.is_finite() || !e.is_finite() {
            all_finite = false;
            break;
        }
        max_peak = max_peak.max(peak);
        let ret = e / e0.max(1e-12);
        max_ret = max_ret.max(ret);
        max_e_drift = max_e_drift.max((e - e0).abs() / e0.max(1e-12));
        max_m_drift = max_m_drift.max((m - m0).abs() / m0.abs().max(1.0));
        if !periodic && (v[0] != 0.0 || v[n - 1] != 0.0) {
            wall_ok = false;
        }
    }

    let bounded_peak = max_peak < 2.48;
    let energy_non_increasing = max_ret <= 1.0 + energy_drift_tol;
    let mass_conserved = max_m_drift <= mass_drift_tol;
    let passed = all_finite && bounded_peak && energy_non_increasing && mass_conserved && wall_ok;
    TelemetryDiagnosticReport {
        label: label.to_string(),
        all_finite,
        bounded_peak,
        energy_non_increasing,
        mass_conserved,
        reflective_wall_zero_flux: wall_ok,
        max_peak,
        max_energy_retention: max_ret,
        max_rel_energy_drift: max_e_drift,
        max_rel_mass_drift: max_m_drift,
        passed,
    }
}

pub fn run_all_soliton_telemetry_diagnostics_json() -> String {
    let reports = vec![
        run_bbm_boussinesq_telemetry_diagnostic("bbm_periodic_inviscid", true, 0.0, 300, 1e-6, 1e-10, false),
        run_bbm_boussinesq_telemetry_diagnostic("bbm_reflective_inviscid", false, 0.0, 300, 1e-4, 1e-3, false),
        run_bbm_boussinesq_telemetry_diagnostic("bbm_reflective_viscous", false, 0.012, 300, 1e-4, 0.05, false),
        run_bbm_boussinesq_telemetry_diagnostic("bad_boussinesq_control", false, 0.0, 160, 1e-3, 1e-2, true),
    ];
    let items: Vec<String> = reports.iter().map(|r| r.to_json()).collect();
    format!("{{\"reports\":[{}]}}", items.join(","))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_soliton_bus_matches_lean_check_figures() {
        let s = simulate_soliton_bus(&SolitonBusParams::default()).expect("default bus ok");
        assert_eq!(s.hud.payload_bits, 64);
        assert!((s.hud.decode_latency_ns - 24.0).abs() < 1e-12);
        assert!((s.hud.unbuffered_length_m - 4.8).abs() < 1e-12);
        assert!((s.hud.crow_length_mm - 24.0).abs() < 1e-12);
        assert!((s.hud.crow_compression_x - 200.0).abs() < 1e-10);
        assert!((s.hud.klein_rectification - 101.0).abs() < 1e-12);
        assert!((s.hud.cphase_length_scale - 0.2).abs() < 1e-12);
        assert!((s.hud.cryo_cw_power_mw - 281.25).abs() < 1e-9);
        assert!((s.hud.cryo_pwm_power_mw - 105.46875).abs() < 1e-9);
        assert!(s.hud.cryo_within_budget);
        assert!((s.hud.oam_qfim_4l2 - 16.0).abs() < 1e-12);
        assert!((s.hud.lhat_net_readout_gain - 1.0).abs() < 1e-12);
        assert_eq!(s.hud.concurrent_bus_lanes, 28_800);
        assert_eq!(s.nodes.len(), 7);
        assert_eq!(s.measurement_taps.len(), 9);
        assert!(s.warnings.is_empty());
    }

    #[test]
    fn soliton_bus_flags_cryo_overbudget_and_lhat_deficit() {
        let p = SolitonBusParams {
            node_count: 500,
            pwm_duty: 0.9,
            lhat_bragg_layers: 480,
            eod_gain: 4.0,
            oam_charge: 0,
            ..Default::default()
        };
        let s = simulate_soliton_bus(&p).expect("overbudget bus ok");
        assert!(!s.hud.cryo_within_budget);
        assert!(s.hud.lhat_net_readout_gain < 0.3);
        assert_eq!(s.warnings.len(), 3);
    }

    #[test]
    fn bbm_boussinesq_telemetry_diagnostics_pass_and_catch_bad_boussinesq() {
        let per = run_bbm_boussinesq_telemetry_diagnostic("bbm_periodic_inviscid", true, 0.0, 300, 1e-6, 1e-10, false);
        assert!(per.passed, "periodic inviscid failed: {:?}", per);
        assert!(per.max_rel_energy_drift < 1e-9);
        assert!(per.max_rel_mass_drift < 1e-12);

        let refl = run_bbm_boussinesq_telemetry_diagnostic("bbm_reflective_inviscid", false, 0.0, 300, 1e-4, 1e-3, false);
        assert!(refl.passed, "reflective inviscid failed: {:?}", refl);
        assert!(refl.reflective_wall_zero_flux);

        let visc = run_bbm_boussinesq_telemetry_diagnostic("bbm_reflective_viscous", false, 0.012, 300, 1e-4, 0.05, false);
        assert!(visc.passed, "reflective viscous failed: {:?}", visc);
        assert!(visc.max_energy_retention <= 1.0 + 1e-4);

        let bad = run_bbm_boussinesq_telemetry_diagnostic("bad_boussinesq_control", false, 0.0, 160, 1e-3, 1e-2, true);
        assert!(!bad.passed, "ill-posed bad Boussinesq control must fail telemetry diagnostics!");
        assert!(!bad.energy_non_increasing || !bad.bounded_peak);
    }
}
