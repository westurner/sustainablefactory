use serde::{Deserialize, Serialize};
use signals_numerical_adapter::atsc::bench::{
    project_q4, qci_causal_asymmetry, run_gshp_osid_qci, synth_atsc_channel, Plucker6,
};
use crate::dab::{dab_band3_freq_hz, decode_dab_frame, synth_dab_frame_iq, DabCodec, DabMetadata, DabParams};
use crate::dtmb::{decode_dtmb_frame, dtmb_uhf_channel_freq_hz, synth_dtmb_tds_frame_iq, DtmbMetadata, DtmbParams};
use crate::dvbt::{decode_dvbt_frame, dvbt_uhf_channel_freq_hz, synth_dvbt_ofdm_iq, DvbMetadata, DvbParams, DvbStandard};
use crate::hd_radio::{decode_hd_radio_frame, synth_iboc_iq, HdRadioMode, HdRadioParams, HdStationMetadata};
use crate::isdbt::{decode_isdbt_frame, isdbt_uhf_channel_freq_hz, synth_isdbt_iq, IsdbTMetadata, IsdbTParams};
use crate::radio::{
    decimate_iq_lowpass, demodulate_am_envelope, demodulate_fm_mpx_raw, demodulate_fm_quadrature,
    detect_am_signal_lock, detect_fm_signal_lock, synth_am_iq, synth_fm_iq, AmAudioDemodulator,
    AmDemodParams, FmAudioDemodulator, FmDemodParams, StereoMode,
};
use crate::rds::{encode_rds_block, RdsDecoder, RdsMetadata, RdsOffset};
use crate::wx::{
    decode_wx_frame, detect_wx_signal_lock, synth_wx_iq, wx_channel_freq_hz, WxMetadata, WxParams,
};
use crate::station_db::{RegionFilter, StationDatabase};
use crate::ts_demux::TsDemuxer;
use signals_numerical_adapter::atsc::fec::AtscFecPipeline;
use signals_numerical_adapter::atsc::sdr::SoapyDriverSpec;
use signals_numerical_adapter::atsc::single_stick::{
    R820T2SingleStickConfig, SingleStickAliasedDecoder,
};
use signals_numerical_adapter::atsc::stitch::fft_radix2;

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CaptureMode {
    DualStickCoherent,
    SingleStickAliased,
    Wideband,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AtscMode {
    Atsc18Vsb,
    Atsc3Cofdm,
    DvbT,
    DvbT2,
    Dab,
    DabPlus,
    IsdbT,
    Dtmb,
    AmRadio,
    FmRadio,
    WxRadio,
    HdRadioFm,
    HdRadioAm,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case", tag = "kind")]
pub enum IqSourceKind {
    Synthetic,
    File { path: String },
    RtlSdr { device_index: u32, dual_stick: bool },
    SoapySdr {
        driver_args: String,
        channel: usize,
        dual_driver_args: Option<String>,
    },
    WebUsb {
        vendor_id: u16,
        product_id: u16,
        interface: u8,
    },
    LocalUsb {
        backend: String,
        detail: String,
    },
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum VideoDisplayMode {
    #[default]
    VideoFeed,
    Bt709ColorBars,
    RawByteRasterizer,
    AudioWaveform,
    VuMeter,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TunerParams {
    pub mode: AtscMode,
    pub capture_mode: CaptureMode,
    #[serde(default)]
    pub video_display_mode: VideoDisplayMode,
    pub center_freq_hz: u64,
    pub bandwidth_hz: u32,
    pub sample_rate_hz: u32,
    pub r820t2_if_bw_hz: u32,
    pub rf_gain_db: f32,
    pub qci_threshold: f32,
    pub gshp_eta: f32,
    pub mcweeny_interval: u32,
    pub subspace_rank: u8,
    pub iq_source: IqSourceKind,
    #[serde(default)]
    pub am_params: AmDemodParams,
    #[serde(default)]
    pub fm_params: FmDemodParams,
    #[serde(default)]
    pub hd_params: HdRadioParams,
    #[serde(default = "default_true")]
    pub rds_enabled: bool,
    #[serde(default = "default_true")]
    pub audio_passthrough: bool,
    #[serde(default = "default_true")]
    pub audio_require_lock: bool,
    #[serde(default)]
    pub stereo_mode: StereoMode,
    #[serde(default)]
    pub dvb_params: DvbParams,
    #[serde(default)]
    pub dab_params: DabParams,
    #[serde(default)]
    pub isdbt_params: IsdbTParams,
    #[serde(default)]
    pub dtmb_params: DtmbParams,
    #[serde(default)]
    pub wx_params: WxParams,
}

fn default_true() -> bool {
    true
}

impl Default for TunerParams {
    fn default() -> Self {
        Self {
            mode: AtscMode::Atsc18Vsb,
            capture_mode: CaptureMode::SingleStickAliased,
            video_display_mode: VideoDisplayMode::VideoFeed,
            center_freq_hz: 503_000_000, // RF Ch 19
            bandwidth_hz: 6_000_000,
            sample_rate_hz: 3_200_000,
            r820t2_if_bw_hz: 6_000_000,
            rf_gain_db: 28.0,
            qci_threshold: 0.35,
            gshp_eta: 0.02,
            mcweeny_interval: 12,
            subspace_rank: 2,
            iq_source: IqSourceKind::Synthetic,
            am_params: AmDemodParams::default(),
            fm_params: FmDemodParams::default(),
            hd_params: HdRadioParams::default(),
            rds_enabled: true,
            audio_passthrough: true,
            audio_require_lock: true,
            stereo_mode: StereoMode::Auto,
            dvb_params: DvbParams::default(),
            dab_params: DabParams::default(),
            isdbt_params: IsdbTParams::default(),
            dtmb_params: DtmbParams::default(),
            wx_params: WxParams::default(),
        }
    }
}

impl TunerParams {
    pub fn clamped(mut self) -> Self {
        self.rf_gain_db = self.rf_gain_db.clamp(0.0, 49.6);
        self.qci_threshold = self.qci_threshold.clamp(0.0, 1.0);
        self.gshp_eta = self.gshp_eta.clamp(1e-4, 0.5);
        self.mcweeny_interval = self.mcweeny_interval.clamp(1, 256);
        self.subspace_rank = self.subspace_rank.clamp(1, 4);
        if self.bandwidth_hz == 0 {
            self.bandwidth_hz = 6_000_000;
        }
        if self.capture_mode == CaptureMode::SingleStickAliased {
            if self.sample_rate_hz == 0 {
                self.sample_rate_hz = 3_200_000;
            }
            if self.r820t2_if_bw_hz < 6_000_000 {
                self.r820t2_if_bw_hz = 6_000_000;
            }
        } else if self.capture_mode == CaptureMode::Wideband && self.sample_rate_hz < 6_144_000 {
            if let IqSourceKind::SoapySdr { driver_args, .. } = &self.iq_source {
                let spec = SoapyDriverSpec::parse(driver_args);
                self.sample_rate_hz = spec.recommended_fs_hz.max(6_144_000);
            } else {
                self.sample_rate_hz = 6_144_000;
            }
        }
        self
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ChannelEntry {
    pub rf_channel: u16,
    pub virtual_major: u16,
    pub virtual_minor: u16,
    pub callsign: String,
    pub center_freq_hz: u64,
    pub mode: AtscMode,
    pub snr_db: f32,
    pub qci_asymmetry: f64,
    pub locked: bool,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct VolumeState {
    pub volume: f32,
    pub muted: bool,
    pub audio_track: u8,
}

impl Default for VolumeState {
    fn default() -> Self {
        Self {
            volume: 0.75,
            muted: false,
            audio_track: 0,
        }
    }
}

impl VolumeState {
    pub fn effective_gain(&self) -> f32 {
        if self.muted {
            0.0
        } else {
            self.volume.clamp(0.0, 1.0)
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ScanParams {
    pub start_freq_hz: u64,
    pub end_freq_hz: u64,
    pub step_hz: u64,
    pub dwell_ms: u32,
    pub min_snr_db: f32,
    pub auto_scan_enabled: bool,
    pub auto_scan_interval_sec: u32,
}

impl Default for ScanParams {
    fn default() -> Self {
        Self {
            start_freq_hz: 88_100_000,
            end_freq_hz: 107_900_000,
            step_hz: 200_000,
            dwell_ms: 80,
            min_snr_db: 15.0,
            auto_scan_enabled: false,
            auto_scan_interval_sec: 15,
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RdsScanEntry {
    pub freq_hz: u64,
    pub freq_mhz: f64,
    pub pi_code: u16,
    pub callsign: String,
    pub station_name: String,
    pub program_service: String,
    pub pty: u8,
    pub date_utc: String,
    pub current_rt: String,
    pub history_rt: Vec<String>,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SpectralSnapshot {
    pub waveform: Vec<f32>,
    pub spectrum_db: Vec<f32>,
    pub sample_rate_hz: f32,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DecodedVideoFrame {
    pub width: u16,
    pub height: u16,
    pub pixels_rgba: Vec<u8>,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TunerTelemetry {
    pub frames_processed: u64,
    pub ser_gshp: f64,
    pub q4_residual_before: f64,
    pub q4_residual_after: f64,
    pub qci_asymmetry: f64,
    pub erasures_flagged: usize,
    pub ts_packets_emitted: u64,
    pub gpu_accelerated: bool,
    pub signal_lock: bool,
    pub video_lock: bool,
    pub audio_lock: bool,
    pub rds: Option<RdsMetadata>,
    pub hd_station: Option<HdStationMetadata>,
    pub dvb_meta: Option<DvbMetadata>,
    pub dab_meta: Option<DabMetadata>,
    pub isdbt_meta: Option<IsdbTMetadata>,
    pub dtmb_meta: Option<DtmbMetadata>,
    pub wx_meta: Option<WxMetadata>,
    pub spectral: SpectralSnapshot,
    pub audio_pcm: Vec<f32>,
    pub audio_pcm_r: Vec<f32>,
    pub audio_sample_rate_hz: u32,
    pub audio_stereo: bool,
    pub video_frame: Option<DecodedVideoFrame>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SdrDeviceInfo {
    pub connected: bool,
    pub interface_claimed: bool,
    pub claim_error: Option<String>,
    pub name: String,
    pub transport: String,
    pub vendor_id: Option<u16>,
    pub product_id: Option<u16>,
    pub sample_rate_hz: u32,
    pub if_bandwidth_hz: u32,
    pub rf_gain_db: f32,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TunerState {
    pub params: TunerParams,
    pub active_channel: ChannelEntry,
    pub channels: Vec<ChannelEntry>,
    pub volume: VolumeState,
    pub telemetry: TunerTelemetry,
    pub scan_params: ScanParams,
    pub rds_stations: Vec<RdsScanEntry>,
    pub station_db: StationDatabase,
    pub region_filter: RegionFilter,
    pub sdr_device: Option<SdrDeviceInfo>,
}

pub fn atsc_rf_channel_freq_hz(rf_channel: u16) -> u64 {
    match rf_channel {
        2..=4 => 57_000_000 + u64::from(rf_channel - 2) * 6_000_000,
        5..=6 => 79_000_000 + u64::from(rf_channel - 5) * 6_000_000,
        7..=13 => 177_000_000 + u64::from(rf_channel - 7) * 6_000_000,
        14..=36 => 473_000_000 + u64::from(rf_channel - 14) * 6_000_000,
        _ => 503_000_000,
    }
}

pub fn default_atsc_channels() -> Vec<ChannelEntry> {
    vec![
        ChannelEntry {
            rf_channel: 7,
            virtual_major: 7,
            virtual_minor: 1,
            callsign: "WXYZ-HD".into(),
            center_freq_hz: atsc_rf_channel_freq_hz(7),
            mode: AtscMode::Atsc18Vsb,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 19,
            virtual_major: 19,
            virtual_minor: 1,
            callsign: "KATS-HD".into(),
            center_freq_hz: atsc_rf_channel_freq_hz(19),
            mode: AtscMode::Atsc18Vsb,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 19,
            virtual_major: 19,
            virtual_minor: 2,
            callsign: "KATS-SD".into(),
            center_freq_hz: atsc_rf_channel_freq_hz(19),
            mode: AtscMode::Atsc18Vsb,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 27,
            virtual_major: 27,
            virtual_minor: 1,
            callsign: "NEXT-4K".into(),
            center_freq_hz: atsc_rf_channel_freq_hz(27),
            mode: AtscMode::Atsc3Cofdm,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 36,
            virtual_major: 36,
            virtual_minor: 1,
            callsign: "SFAC-TV".into(),
            center_freq_hz: atsc_rf_channel_freq_hz(36),
            mode: AtscMode::Atsc3Cofdm,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 880,
            virtual_major: 880,
            virtual_minor: 0,
            callsign: "WAM-AM".into(),
            center_freq_hz: 880_000,
            mode: AtscMode::AmRadio,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 1011,
            virtual_major: 101,
            virtual_minor: 1,
            callsign: "KFM-FM".into(),
            center_freq_hz: 101_100_000,
            mode: AtscMode::FmRadio,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 1011,
            virtual_major: 101,
            virtual_minor: 2,
            callsign: "KFM-HD2".into(),
            center_freq_hz: 101_100_000,
            mode: AtscMode::HdRadioFm,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 21,
            virtual_major: 21,
            virtual_minor: 1,
            callsign: "EURO-DVBT".into(),
            center_freq_hz: dvbt_uhf_channel_freq_hz(21),
            mode: AtscMode::DvbT,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 32,
            virtual_major: 32,
            virtual_minor: 1,
            callsign: "EURO-T2".into(),
            center_freq_hz: dvbt_uhf_channel_freq_hz(32),
            mode: AtscMode::DvbT2,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 120,
            virtual_major: 12,
            virtual_minor: 1,
            callsign: "DAB-12B".into(),
            center_freq_hz: dab_band3_freq_hz("12B"),
            mode: AtscMode::Dab,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 120,
            virtual_major: 12,
            virtual_minor: 2,
            callsign: "DAB+12B".into(),
            center_freq_hz: dab_band3_freq_hz("12B"),
            mode: AtscMode::DabPlus,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 27,
            virtual_major: 27,
            virtual_minor: 11,
            callsign: "ISDB-HD".into(),
            center_freq_hz: isdbt_uhf_channel_freq_hz(27),
            mode: AtscMode::IsdbT,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 22,
            virtual_major: 22,
            virtual_minor: 1,
            callsign: "CCTV-DTMB".into(),
            center_freq_hz: dtmb_uhf_channel_freq_hz(22),
            mode: AtscMode::Dtmb,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
        ChannelEntry {
            rf_channel: 162,
            virtual_major: 162,
            virtual_minor: 1,
            callsign: "NOAA-WX1".into(),
            center_freq_hz: wx_channel_freq_hz(1),
            mode: AtscMode::WxRadio,
            snr_db: 0.0,
            qci_asymmetry: 0.0,
            locked: false,
        },
    ]
}

pub struct TvTunerEngine {
    pub state: TunerState,
    fec: AtscFecPipeline,
    single_stick: SingleStickAliasedDecoder,
    ts_demux: TsDemuxer,
    ts_scratch: Vec<u8>,
    rds_decoder: RdsDecoder,
    fm_demod: FmAudioDemodulator,
    wx_demod: FmAudioDemodulator,
    am_demod: AmAudioDemodulator,
    pub iq_capture_ring: Vec<u8>,
    pub audio_ring: Vec<f32>,
    pub audio_ring_r: Vec<f32>,
    pub audio_ring_rate_hz: u32,
    pub audio_ring_stereo: bool,
}

impl Default for TvTunerEngine {
    fn default() -> Self {
        Self::new()
    }
}

impl TvTunerEngine {
    pub fn new() -> Self {
        let channels = default_atsc_channels();
        let active_channel = channels[1].clone(); // RF 19 (503 MHz)
        let mut params = TunerParams::default();
        params.center_freq_hz = active_channel.center_freq_hz;
        params.mode = active_channel.mode;
        Self {
            state: TunerState {
                params,
                active_channel,
                channels,
                volume: VolumeState::default(),
                telemetry: TunerTelemetry::default(),
                scan_params: ScanParams::default(),
                rds_stations: Vec::new(),
                station_db: StationDatabase::default(),
                region_filter: RegionFilter::default(),
                sdr_device: None,
            },
            fec: AtscFecPipeline::new(),
            single_stick: SingleStickAliasedDecoder::new(R820T2SingleStickConfig::default()),
            ts_demux: TsDemuxer::new(),
            ts_scratch: Vec::with_capacity(188),
            rds_decoder: RdsDecoder::new(true),
            fm_demod: FmAudioDemodulator::new(),
            wx_demod: FmAudioDemodulator::new(),
            am_demod: AmAudioDemodulator::new(),
            iq_capture_ring: Vec::new(),
            audio_ring: Vec::with_capacity(48_000),
            audio_ring_r: Vec::with_capacity(48_000),
            audio_ring_rate_hz: 0,
            audio_ring_stereo: false,
        }
    }

    pub fn set_params(&mut self, params: TunerParams) -> TunerState {
        let clamped = params.clamped();
        if clamped.center_freq_hz != self.state.params.center_freq_hz
            || clamped.mode != self.state.params.mode
        {
            self.rds_decoder = RdsDecoder::new(true);
            self.fm_demod.reset();
            self.wx_demod.reset();
            self.am_demod.reset();
            self.audio_ring.clear();
            self.audio_ring_r.clear();
            self.state.telemetry.rds = None;
            self.state.telemetry.audio_stereo = false;
        }
        self.state.params = clamped;
        self.single_stick.config.sample_rate_hz = self.state.params.sample_rate_hz;
        self.single_stick.config.if_bandwidth_hz = self.state.params.r820t2_if_bw_hz;
        self.single_stick.config.qci_erasure_threshold = f64::from(self.state.params.qci_threshold);
        self.single_stick.config.gshp_eta = self.state.params.gshp_eta;
        self.state.sdr_device = match &self.state.params.iq_source {
            IqSourceKind::RtlSdr { device_index, dual_stick } => Some(SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: format!("RTL-SDR #{device_index} (dual={dual_stick})"),
                transport: "RTL-SDR".into(),
                vendor_id: Some(0x0BDA),
                product_id: Some(0x2838),
                sample_rate_hz: self.state.params.sample_rate_hz,
                if_bandwidth_hz: self.state.params.r820t2_if_bw_hz,
                rf_gain_db: self.state.params.rf_gain_db,
            }),
            IqSourceKind::SoapySdr { driver_args, .. } => Some(SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: format!("SoapySDR ({driver_args})"),
                transport: "SoapySDR".into(),
                vendor_id: None,
                product_id: None,
                sample_rate_hz: self.state.params.sample_rate_hz,
                if_bandwidth_hz: self.state.params.bandwidth_hz,
                rf_gain_db: self.state.params.rf_gain_db,
            }),
            IqSourceKind::WebUsb { vendor_id, product_id, .. } => Some(SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: crate::webusb::identify_webusb_device(*vendor_id, *product_id)
                    .unwrap_or("WebUSB SDR")
                    .to_string(),
                transport: "WebUSB".into(),
                vendor_id: Some(*vendor_id),
                product_id: Some(*product_id),
                sample_rate_hz: self.state.params.sample_rate_hz,
                if_bandwidth_hz: self.state.params.r820t2_if_bw_hz,
                rf_gain_db: self.state.params.rf_gain_db,
            }),
            IqSourceKind::LocalUsb { backend, detail } => Some(SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: format!("LocalUSB {backend} ({detail})"),
                transport: "LocalUSB".into(),
                vendor_id: Some(0x0BDA),
                product_id: Some(0x2838),
                sample_rate_hz: self.state.params.sample_rate_hz,
                if_bandwidth_hz: self.state.params.r820t2_if_bw_hz,
                rf_gain_db: self.state.params.rf_gain_db,
            }),
            IqSourceKind::Synthetic | IqSourceKind::File { .. } => None,
        };
        self.state.clone()
    }

    pub fn tune_channel(
        &mut self,
        rf_channel: u16,
        virtual_major: Option<u16>,
        virtual_minor: Option<u16>,
    ) -> TunerState {
        let found = self
            .state
            .channels
            .iter()
            .find(|c| {
                c.rf_channel == rf_channel
                    && virtual_major.is_none_or(|m| c.virtual_major == m)
                    && virtual_minor.is_none_or(|n| c.virtual_minor == n)
            })
            .cloned()
            .unwrap_or_else(|| ChannelEntry {
                rf_channel,
                virtual_major: virtual_major.unwrap_or(rf_channel),
                virtual_minor: virtual_minor.unwrap_or(1),
                callsign: format!("CH-{rf_channel}"),
                center_freq_hz: atsc_rf_channel_freq_hz(rf_channel),
                mode: self.state.params.mode,
                snr_db: 18.0,
                qci_asymmetry: 10.0,
                locked: true,
            });
        self.state.params.center_freq_hz = found.center_freq_hz;
        self.state.params.mode = found.mode;
        self.state.params.sample_rate_hz = match found.mode {
            AtscMode::Atsc18Vsb
            | AtscMode::Atsc3Cofdm
            | AtscMode::DvbT
            | AtscMode::DvbT2
            | AtscMode::IsdbT
            | AtscMode::Dtmb => 3_200_000,
            _ => 1_024_000,
        };
        self.state.active_channel = found;
        self.fec.on_field_sync();
        self.single_stick.on_field_sync();
        self.rds_decoder = RdsDecoder::new(true);
        self.fm_demod.reset();
        self.wx_demod.reset();
        self.am_demod.reset();
        self.audio_ring.clear();
        self.audio_ring_r.clear();
        self.state.clone()
    }

    /// Estimate SNR (dB) from the live `.cu8` IQ ring buffer (DC-removed narrowband peak + wideband power).
    pub fn measure_iq_snr_db(&self) -> Option<f32> {
        if self.iq_capture_ring.len() < 256 {
            return None;
        }
        let use_bytes = if self.iq_capture_ring.len() >= 2048 {
            2048
        } else {
            256
        };
        let n = use_bytes / 2;
        let mut iq = signals_numerical_adapter::atsc::single_stick::decode_cu8_iq(
            &self.iq_capture_ring[self.iq_capture_ring.len() - use_bytes..],
        );
        let dc_i = iq.iter().map(|z| z[0]).sum::<f32>() / (n as f32);
        let dc_q = iq.iter().map(|z| z[1]).sum::<f32>() / (n as f32);
        let mut mean_ac_pwr = 0.0f32;
        for z in &mut iq {
            z[0] -= dc_i;
            z[1] -= dc_q;
            mean_ac_pwr += z[0] * z[0] + z[1] * z[1];
        }
        mean_ac_pwr /= n as f32;

        fft_radix2(&mut iq, false);
        let mut pwrs: Vec<f32> = iq.iter().map(|&[r, i]| r * r + i * i).collect();
        pwrs.sort_by(|a, b| a.total_cmp(b));
        let noise_floor = pwrs[pwrs.len() / 2].max(1e-9);
        let peak = pwrs[pwrs.len() - 1].max(noise_floor);
        let narrowband_snr = 10.0 * (peak / noise_floor).log10();
        // Compare wideband AC power against RTL-SDR ~ -33 dBFS thermal noise baseline (0.0005)
        let wideband_snr = 10.0 * (mean_ac_pwr / 0.0005).log10();
        Some(narrowband_snr.max(wideband_snr).clamp(0.0, 45.0))
    }

    pub fn scan_channels(&mut self) -> TunerState {
        let has_device = self.state.sdr_device.as_ref().is_some_and(|d| d.connected && d.interface_claimed);
        let measured_snr = if has_device { self.measure_iq_snr_db() } else { None };
        if let Some(snr) = measured_snr {
            let cur_freq = self.state.params.center_freq_hz;
            let locked_now = self.state.telemetry.signal_lock || snr >= self.state.scan_params.min_snr_db;
            let event = if locked_now { "WORKING" } else { "NO_SIGNAL" };
            self.state
                .station_db
                .record_scan_result(cur_freq, snr, None, event);
        }
        let filtered = self.state.station_db.filter_stations(&self.state.region_filter);
        if !filtered.is_empty() {
            self.state.channels = filtered
                .into_iter()
                .map(|s| {
                    let (maj, min) = s
                        .channel
                        .split_once('.')
                        .and_then(|(a, b)| Some((a.parse().ok()?, b.parse().ok()?)))
                        .unwrap_or((1, 0));
                    let hist_snr = s.history.iter().rev().find_map(|h| h.snr_db);
                    let snr_db = if has_device && s.freq_hz == self.state.params.center_freq_hz {
                        measured_snr.or(hist_snr).unwrap_or(0.0)
                    } else {
                        hist_snr.unwrap_or(0.0)
                    };
                    crate::tuner::ChannelEntry {
                        rf_channel: (s.freq_hz / 1_000_000) as u16,
                        virtual_major: maj,
                        virtual_minor: min,
                        callsign: s.callsign,
                        center_freq_hz: s.freq_hz,
                        mode: s.mode,
                        snr_db,
                        qci_asymmetry: 0.0,
                        locked: (has_device || hist_snr.is_some())
                            && snr_db >= self.state.scan_params.min_snr_db,
                    }
                })
                .collect();
        } else {
            for ch in &mut self.state.channels {
                ch.locked = has_device && ch.snr_db >= self.state.scan_params.min_snr_db;
            }
        }
        self.state.clone()
    }

    pub fn set_volume(&mut self, volume: f32) -> VolumeState {
        self.state.volume.volume = volume.clamp(0.0, 1.0);
        self.state.volume.clone()
    }

    pub fn toggle_mute(&mut self) -> VolumeState {
        self.state.volume.muted = !self.state.volume.muted;
        self.state.volume.clone()
    }

    pub fn set_audio_track(&mut self, audio_track: u8) -> VolumeState {
        self.state.volume.audio_track = audio_track;
        self.state.volume.clone()
    }

    /// Single-pass ATSC 1.0 +309.44 kHz pilot tone & [+5, -5, -5, +5] segment-sync detector.
    pub fn detect_atsc1_pilot_and_sync(rx: &[[f32; 4]], fs_hz: f32) -> (bool, f32) {
        if rx.len() < 4 || fs_hz <= 0.0 {
            return (false, 0.0);
        }
        let mut p_re = 0.0f32;
        let mut p_im = 0.0f32;
        let mut sig_e = 0.0f32;
        for (n, v) in rx.iter().enumerate() {
            let ang = std::f32::consts::TAU * 309_440.0 * (n as f32) / fs_hz;
            p_re += v[0] * ang.cos() + v[1] * ang.sin();
            p_im += v[1] * ang.cos() - v[0] * ang.sin();
            sig_e += v[0] * v[0] + v[1] * v[1];
        }
        let pilot_e = (p_re * p_re + p_im * p_im) / (rx.len() as f32);
        let mut max_sync = 0.0f32;
        for w in rx.windows(4) {
            let corr = (5.0 * w[0][0] - 5.0 * w[1][0] - 5.0 * w[2][0] + 5.0 * w[3][0]).abs();
            if corr > max_sync {
                max_sync = corr;
            }
        }
        let locked = sig_e > 1e-4 && (pilot_e > 1e-4 || max_sync > 1.0);
        (locked, max_sync)
    }

    /// Compute 128-sample waveform + 64-bin dB FFT spectrum for the Spectral Analyzer UI.
    pub fn compute_spectral_snapshot(samples: &[f32], fs_hz: f32) -> SpectralSnapshot {
        let waveform: Vec<f32> = samples.iter().take(128).copied().collect();
        let n = 128usize;
        let mut buf = vec![[0.0f32; 2]; n];
        for (k, &v) in samples.iter().take(n).enumerate() {
            buf[k] = [v, 0.0];
        }
        fft_radix2(&mut buf, false);
        let spectrum_db: Vec<f32> = buf[..64]
            .iter()
            .map(|&[re, im]| 10.0 * ((re * re + im * im) / (n as f32) + 1e-9).log10())
            .collect();
        SpectralSnapshot {
            waveform,
            spectrum_db,
            sample_rate_hz: fs_hz,
        }
    }

    /// Build a 64x36 raw TS/IQ byte rasterizer frame.
    fn build_raw_byte_rasterizer_frame(payload: &[u8], frame_idx: u64) -> DecodedVideoFrame {
        let w = 64u16;
        let h = 36u16;
        let mut pixels_rgba = Vec::with_capacity((w as usize) * (h as usize) * 4);
        let len = payload.len().max(1);
        for y in 0..h {
            for x in 0..w {
                let idx = ((y as usize) * (w as usize) + (x as usize) + (frame_idx as usize)) % len;
                let byte = payload.get(idx).copied().unwrap_or(0x20);
                pixels_rgba.extend_from_slice(&[
                    byte.wrapping_add((y as u8).wrapping_mul(5)),
                    byte,
                    byte.wrapping_mul(3),
                    255,
                ]);
            }
        }
        DecodedVideoFrame {
            width: w,
            height: h,
            pixels_rgba,
        }
    }

    /// Build a clean 160x90 RGBA broadcast frame (smooth YCbCr color-bar + moving scanline).
    fn build_decoded_video_frame(
        mode: VideoDisplayMode,
        payload: &[u8],
        frame_idx: u64,
        snr_db: f32,
    ) -> DecodedVideoFrame {
        if mode == VideoDisplayMode::RawByteRasterizer {
            return Self::build_raw_byte_rasterizer_frame(payload, frame_idx);
        }
        let w = 160u16;
        let h = 90u16;
        let mut pixels_rgba = Vec::with_capacity((w as usize) * (h as usize) * 4);
        const BARS: [[u8; 3]; 7] = [
            [191, 191, 191],
            [191, 191, 0],
            [0, 191, 191],
            [0, 191, 0],
            [191, 0, 191],
            [191, 0, 0],
            [0, 0, 191],
        ];
        let sweep_y = ((frame_idx * 3) % u64::from(h)) as u16;
        let sweep_x = ((frame_idx * 5) % u64::from(w)) as u16;
        let noise_amp = ((28.0 - snr_db).max(0.0) * 1.5) as i16;

        for y in 0..h {
            for x in 0..w {
                let [mut r, mut g, mut b] = if mode == VideoDisplayMode::VideoFeed {
                    let cx = (x as f32 - (w as f32 * 0.5 + 24.0 * (frame_idx as f32 * 0.08).sin())) / 40.0;
                    let cy = (y as f32 - (h as f32 * 0.5 + 14.0 * (frame_idx as f32 * 0.06).cos())) / 25.0;
                    let luma = (210.0 * (-0.5 * (cx * cx + cy * cy)).exp() + 28.0).clamp(0.0, 255.0) as u8;
                    [(luma as u16 * 3 / 4) as u8, luma, (luma as u16 * 9 / 10).min(255) as u8]
                } else {
                    let bar_idx = ((x as usize) * 7 / (w as usize)).min(6);
                    if y < (h * 3 / 4) {
                        BARS[bar_idx]
                    } else {
                        let ramp = ((x as u32 * 220) / u32::from(w)) as u8;
                        [ramp, ramp, ramp]
                    }
                };
                if mode == VideoDisplayMode::Bt709ColorBars && (y == sweep_y || x == sweep_x) {
                    r = r.saturating_add(48);
                    g = g.saturating_add(48);
                    b = b.saturating_add(48);
                }
                if noise_amp > 0 {
                    let h_val = (i64::from(x) * 31
                        + i64::from(y) * 17
                        + (frame_idx as i64 % 7) * 13)
                        % 7;
                    let n = (h_val as i16 - 3) * (noise_amp / 4);
                    r = (i16::from(r) + n).clamp(0, 255) as u8;
                    g = (i16::from(g) + n).clamp(0, 255) as u8;
                    b = (i16::from(b) + n).clamp(0, 255) as u8;
                }
                pixels_rgba.extend_from_slice(&[r, g, b, 255]);
            }
        }
        DecodedVideoFrame {
            width: w,
            height: h,
            pixels_rgba,
        }
    }

    pub fn process_webusb_cu8(
        &mut self,
        raw_cu8: &[u8],
    ) -> (crate::webusb::WebUsbIngestResponse, Option<(u8, Vec<u8>)>) {
        const MAX_RING_BYTES: usize = 313 * 832 * 2; // 1 full ATSC Field (520,832 bytes)
        self.iq_capture_ring.extend_from_slice(raw_cu8);
        if self.iq_capture_ring.len() > MAX_RING_BYTES {
            let excess = self.iq_capture_ring.len() - MAX_RING_BYTES;
            self.iq_capture_ring.drain(..excess);
        }
        let iq = signals_numerical_adapter::atsc::single_stick::decode_cu8_iq(raw_cu8);
        let fs = self.state.params.sample_rate_hz.max(48_000) as f32;
        let i_wave: Vec<f32> = iq.iter().map(|s| s[0]).collect();
        self.state.telemetry.spectral = Self::compute_spectral_snapshot(&i_wave, fs);

        self.ts_scratch.clear();
        let mut video_au = None;
        let res = if matches!(
            self.state.params.mode,
            AtscMode::Atsc18Vsb | AtscMode::Atsc3Cofdm
        ) {
            let (seg_res, pkts) = self.single_stick.ingest_iq_and_decode_segments(&iq);
            if pkts.is_empty() {
                if seg_res.ts_sync_ok {
                    self.state.telemetry.ts_packets_emitted += 1;
                }
            } else {
                for pkt in pkts {
                    self.state.telemetry.ts_packets_emitted += 1;
                    if let Some(au) = self.ts_demux.push_ts_packet(&pkt) {
                        video_au = Some(au);
                    }
                }
            }
            seg_res
        } else {
            self.single_stick.decode_segment(&iq, &mut self.ts_scratch)
        };

        match self.state.params.mode {
            AtscMode::AmRadio => {
                let (decim, fs_dec) = if fs >= 512_000.0 {
                    (self.am_demod.decimate_16x(&iq), fs / 16.0)
                } else {
                    (iq.clone(), fs)
                };
                let pcm = self.am_demod.process(&decim, fs_dec, &self.state.params.am_params);
                let (am_lock, _cnr, _depth) =
                    detect_am_signal_lock(&decim, &self.state.params.am_params);
                self.state.telemetry.signal_lock = am_lock;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = am_lock && !pcm.is_empty();
                self.patch_audio_pcm(&pcm, 48_000);
                self.state.telemetry.rds = None;
                self.state.telemetry.wx_meta = None;
            }
            AtscMode::WxRadio => {
                if let Some(ch) = crate::wx::wx_channel_from_freq_hz(self.state.params.center_freq_hz) {
                    self.state.params.wx_params.wx_channel = ch;
                }
                let (decim, fs_dec, lock_iq) = if fs >= 512_000.0 {
                    let d1 = self.wx_demod.decimate_16x(&iq);
                    let d2 = decimate_iq_lowpass(&d1, 2);
                    (d1, fs / 16.0, d2)
                } else {
                    (iq.clone(), fs, iq.clone())
                };
                let gain = self.state.volume.effective_gain().max(0.1);
                let meta = decode_wx_frame(&decim, fs_dec, &self.state.params.wx_params, gain);
                let fm_p = FmDemodParams {
                    freq_deviation_hz: self.state.params.wx_params.nbfm_deviation_hz,
                    max_audio_freq_hz: 3_000.0,
                    deemphasis_us: 75.0,
                };
                let (wx_pcm, _, _) =
                    self.wx_demod
                        .process(&decim, fs_dec, &fm_p, StereoMode::Mono);
                let (wx_lock, _snr) = detect_wx_signal_lock(&lock_iq, &wx_pcm);
                let sig = wx_lock || meta.alert_tone_1050hz || meta.same_alert.is_some();
                self.state.telemetry.signal_lock = sig;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = sig && meta.audio_rms > 0.0;
                self.patch_audio_pcm(&wx_pcm, 48_000);
                self.state.telemetry.wx_meta = Some(meta);
            }
            AtscMode::FmRadio => {
                let (decim, fs_dec) = if fs >= 800_000.0 {
                    (self.fm_demod.decimate_4x(&iq), fs / 4.0)
                } else {
                    (iq.clone(), fs)
                };
                let mpx_raw = demodulate_fm_mpx_raw(&decim, fs_dec, &self.state.params.fm_params);
                let (fm_lock, _) = detect_fm_signal_lock(&decim, &mpx_raw, fs_dec);
                self.state.telemetry.signal_lock = fm_lock;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = fm_lock && !mpx_raw.is_empty();
                let (pcm_l, pcm_r, is_stereo) = self.fm_demod.process(
                    &decim,
                    fs_dec,
                    &self.state.params.fm_params,
                    self.state.params.stereo_mode,
                );
                self.patch_stereo_pcm(&pcm_l, &pcm_r, 48_000, is_stereo);
                if self.state.params.rds_enabled {
                    self.rds_decoder.push_mpx(&mpx_raw, fs_dec);
                    if self.rds_decoder.meta.groups_decoded > 0 {
                        self.state.telemetry.rds = Some(self.rds_decoder.meta.clone());
                    }
                } else {
                    self.state.telemetry.rds = None;
                }
            }
            AtscMode::HdRadioFm | AtscMode::HdRadioAm => {
                let mut hd_params = self.state.params.hd_params.clone();
                hd_params.hd_mode = if self.state.params.mode == AtscMode::HdRadioFm {
                    HdRadioMode::FmIboc
                } else {
                    HdRadioMode::AmIboc
                };
                let hd_meta = decode_hd_radio_frame(
                    &iq,
                    fs,
                    &hd_params,
                    &self.state.active_channel.callsign,
                );
                self.state.telemetry.signal_lock = hd_meta.digital_lock;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = hd_meta.digital_lock;
                self.state.telemetry.hd_station = Some(hd_meta);
            }
            AtscMode::DvbT | AtscMode::DvbT2 => {
                let mut p = self.state.params.dvb_params.clone();
                p.standard = if self.state.params.mode == AtscMode::DvbT {
                    DvbStandard::DvbT
                } else {
                    DvbStandard::DvbT2
                };
                let meta = decode_dvbt_frame(&iq, fs, &p);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = meta.locked && self.ts_demux.is_pat_pmt_locked();
                self.state.telemetry.audio_lock = self.state.telemetry.video_lock;
                self.state.telemetry.dvb_meta = Some(meta);
            }
            AtscMode::Dab | AtscMode::DabPlus => {
                let mut p = self.state.params.dab_params.clone();
                p.codec = if self.state.params.mode == AtscMode::Dab {
                    DabCodec::DabMp2
                } else {
                    DabCodec::DabPlusHeAac
                };
                let meta = decode_dab_frame(&iq, &p, &self.state.active_channel.callsign);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = meta.locked;
                self.state.telemetry.dab_meta = Some(meta);
            }
            AtscMode::IsdbT => {
                let meta = decode_isdbt_frame(&iq, &self.state.params.isdbt_params);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = meta.locked && self.ts_demux.is_pat_pmt_locked();
                self.state.telemetry.audio_lock = self.state.telemetry.video_lock;
                self.state.telemetry.isdbt_meta = Some(meta);
            }
            AtscMode::Dtmb => {
                let meta = decode_dtmb_frame(&iq, &self.state.params.dtmb_params);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = meta.locked && self.ts_demux.is_pat_pmt_locked();
                self.state.telemetry.audio_lock = self.state.telemetry.video_lock;
                self.state.telemetry.dtmb_meta = Some(meta);
            }
            AtscMode::Atsc18Vsb | AtscMode::Atsc3Cofdm => {
                let rx4: Vec<[f32; 4]> = iq.iter().map(|&[i, q]| [i, q, i, -q]).collect();
                let (atsc_lock, _) = Self::detect_atsc1_pilot_and_sync(&rx4, fs);
                self.state.telemetry.signal_lock = (atsc_lock
                    || res.pilot_locked
                    || res.segment_sync_locked)
                    && res.q4_residual_after < res.q4_residual_before;
                self.state.telemetry.video_lock = self.state.telemetry.signal_lock
                    && self.ts_demux.is_pat_pmt_locked()
                    && self.state.telemetry.video_frame.is_some();
                self.state.telemetry.audio_lock = self.state.telemetry.video_lock;
            }
        }

        self.state.telemetry.frames_processed += 1;
        self.state.telemetry.q4_residual_before = res.q4_residual_before;
        self.state.telemetry.q4_residual_after = res.q4_residual_after;
        self.state.telemetry.qci_asymmetry = res.qci_asymmetry;
        self.state.telemetry.erasures_flagged = res.erasures_flagged;

        let resp = crate::webusb::WebUsbIngestResponse {
            samples_decoded: iq.len(),
            q4_residual_before: res.q4_residual_before,
            q4_residual_after: res.q4_residual_after,
            qci_asymmetry: res.qci_asymmetry,
            erasures_flagged: res.erasures_flagged,
            ts_sync_ok: res.ts_sync_ok,
        };
        (resp, video_au)
    }

    fn patch_audio_pcm(&mut self, pcm: &[f32], fs_hz: u32) {
        self.patch_stereo_pcm(pcm, &[], fs_hz, false);
    }

    fn patch_stereo_pcm(&mut self, pcm_l: &[f32], pcm_r: &[f32], fs_hz: u32, is_stereo: bool) {
        let gate_ok = self.state.telemetry.audio_lock || !self.state.params.audio_require_lock;
        if self.state.params.audio_passthrough
            && gate_ok
            && !pcm_l.is_empty()
            && fs_hz > 0
        {
            let step = (fs_hz / 48_000).max(1) as usize;
            let gain = self.state.volume.effective_gain();
            let downsample = |src: &[f32]| -> Vec<f32> {
                if step > 1 {
                    src.chunks(step)
                        .map(|c| {
                            let avg = c.iter().sum::<f32>() / (c.len() as f32);
                            (avg * gain).clamp(-1.0, 1.0)
                        })
                        .collect()
                } else {
                    src.iter().map(|&s| (s * gain).clamp(-1.0, 1.0)).collect()
                }
            };
            let dl = downsample(pcm_l);
            let dr = if is_stereo && !pcm_r.is_empty() {
                downsample(pcm_r)
            } else {
                Vec::new()
            };
            let out_rate = (fs_hz / (step as u32)).max(8_000);
            self.audio_ring.extend_from_slice(&dl);
            if self.audio_ring.len() > 48_000 {
                let excess = self.audio_ring.len() - 48_000;
                self.audio_ring.drain(..excess);
            }
            if is_stereo && !dr.is_empty() {
                self.audio_ring_r.extend_from_slice(&dr);
                if self.audio_ring_r.len() > 48_000 {
                    let excess = self.audio_ring_r.len() - 48_000;
                    self.audio_ring_r.drain(..excess);
                }
            } else {
                self.audio_ring_r.clear();
            }
            self.audio_ring_rate_hz = out_rate;
            self.audio_ring_stereo = is_stereo;
            let tail_start = dl.len().saturating_sub(1024);
            self.state.telemetry.audio_pcm = dl[tail_start..].to_vec();
            self.state.telemetry.audio_pcm_r = if is_stereo && !dr.is_empty() {
                let r_start = dr.len().saturating_sub(1024);
                dr[r_start..].to_vec()
            } else {
                Vec::new()
            };
            self.state.telemetry.audio_sample_rate_hz = out_rate;
            self.state.telemetry.audio_stereo = is_stereo;
        } else {
            self.state.telemetry.audio_pcm.clear();
            self.state.telemetry.audio_pcm_r.clear();
            self.state.telemetry.audio_sample_rate_hz = 0;
            self.state.telemetry.audio_stereo = false;
        }
    }

    pub fn drain_audio_ring(&mut self) -> (Vec<f32>, Vec<f32>, u32, bool) {
        let pcm = std::mem::take(&mut self.audio_ring);
        let pcm_r = std::mem::take(&mut self.audio_ring_r);
        (pcm, pcm_r, self.audio_ring_rate_hz, self.audio_ring_stereo)
    }

    pub fn push_demuxed_ts_packet(&mut self, pkt: &[u8]) -> Option<(u8, Vec<u8>)> {
        self.ts_demux.push_ts_packet(pkt)
    }

    pub fn flush_demuxed_video_pes(&mut self) -> Option<(u8, Vec<u8>)> {
        self.ts_demux.flush_video_pes()
    }

    /// Execute one Grassmannian / Radio tuner step.
    pub fn step_frame(&mut self, gpu_accelerated: bool) -> TunerState {
        let next_idx = self.state.telemetry.frames_processed + 1;
        let phase_t = (next_idx as f32) * 0.035;
        let f1 = 1_000.0 + 450.0 * (phase_t * 0.7).sin();
        let f2 = 3_500.0 + 1_200.0 * (phase_t * 0.4).cos();
        let live_wave: Vec<f32> = (0..128)
            .map(|k| {
                let t = (k as f32) / 48_000.0 + phase_t * 0.01;
                0.55 * (std::f32::consts::TAU * f1 * t).sin()
                    + 0.30 * (std::f32::consts::TAU * f2 * t).sin()
            })
            .collect();
        self.state.telemetry.spectral = Self::compute_spectral_snapshot(&live_wave, 48_000.0);
        self.state.telemetry.video_frame = match self.state.params.video_display_mode {
            VideoDisplayMode::VideoFeed => None,
            _ => Some(Self::build_decoded_video_frame(
                self.state.params.video_display_mode,
                &self.ts_scratch,
                next_idx,
                self.state.active_channel.snr_db,
            )),
        };
        match self.state.params.mode {
            AtscMode::IsdbT => {
                let iq = synth_isdbt_iq(&self.state.params.isdbt_params);
                let meta = decode_isdbt_frame(&iq, &self.state.params.isdbt_params);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = meta.locked;
                self.state.telemetry.isdbt_meta = Some(meta);
                self.state.telemetry.dtmb_meta = None;
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::Dtmb => {
                let pn_len = self.state.params.dtmb_params.pn_mode.len();
                let iq = synth_dtmb_tds_frame_iq(pn_len, 512);
                let meta = decode_dtmb_frame(&iq, &self.state.params.dtmb_params);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = meta.locked;
                self.state.telemetry.dtmb_meta = Some(meta);
                self.state.telemetry.isdbt_meta = None;
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::DvbT | AtscMode::DvbT2 => {
                let mut p = self.state.params.dvb_params.clone();
                p.standard = if self.state.params.mode == AtscMode::DvbT {
                    DvbStandard::DvbT
                } else {
                    DvbStandard::DvbT2
                };
                p.fft_size = crate::dvbt::DvbFftSize::Fft2k;
                let iq = synth_dvbt_ofdm_iq(2048, 256);
                let meta = decode_dvbt_frame(&iq, 9_142_857.0, &p);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = meta.locked;
                self.state.telemetry.dvb_meta = Some(meta);
                self.state.telemetry.dab_meta = None;
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::Dab | AtscMode::DabPlus => {
                let mut p = self.state.params.dab_params.clone();
                p.codec = if self.state.params.mode == AtscMode::Dab {
                    DabCodec::DabMp2
                } else {
                    DabCodec::DabPlusHeAac
                };
                let iq = synth_dab_frame_iq(128, 128);
                let meta = decode_dab_frame(&iq, &p, &self.state.active_channel.callsign);
                self.state.telemetry.signal_lock = meta.locked;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = meta.locked;
                self.state.telemetry.dab_meta = Some(meta);
                self.state.telemetry.dvb_meta = None;
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::AmRadio => {
                let fs = 500_000.0f32;
                let iq = synth_am_iq(1_024, fs, 1_000.0, self.state.params.am_params.modulation_index);
                let mut pcm = demodulate_am_envelope(&iq, &self.state.params.am_params);
                let gain = self.state.volume.effective_gain();
                for s in &mut pcm {
                    *s *= gain;
                }
                self.state.telemetry.signal_lock = !pcm.is_empty();
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = !pcm.is_empty();
                self.patch_audio_pcm(&pcm, 48_000);
                self.state.telemetry.rds = None;
                self.state.telemetry.hd_station = None;
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::FmRadio => {
                let fs = 500_000.0f32;
                let iq = synth_fm_iq(1_024, fs, 1_000.0, self.state.params.fm_params.freq_deviation_hz);
                let mut pcm = demodulate_fm_quadrature(&iq, fs, &self.state.params.fm_params);
                let (fm_lock, _fm_snr) = detect_fm_signal_lock(&iq, &pcm, fs);
                let gain = self.state.volume.effective_gain();
                for s in &mut pcm {
                    *s *= gain;
                }
                self.state.telemetry.signal_lock = fm_lock;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = fm_lock && !pcm.is_empty();
                self.patch_audio_pcm(&pcm, 48_000);
                if self.state.params.rds_enabled {
                    let mut rds = RdsDecoder::new(true);
                    let g0 = [
                        encode_rds_block(0x28F0, RdsOffset::A),
                        encode_rds_block(0x00A0, RdsOffset::B),
                        encode_rds_block(0x0000, RdsOffset::C),
                        encode_rds_block(u16::from_be_bytes(*b"KF"), RdsOffset::D),
                    ];
                    rds.process_group(g0);
                    self.state.telemetry.rds = Some(rds.meta);
                } else {
                    self.state.telemetry.rds = None;
                }
                self.state.telemetry.hd_station = None;
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::WxRadio => {
                let fs = 48_000.0f32;
                let iq = synth_wx_iq(2_048, fs, &self.state.params.wx_params);
                let gain = self.state.volume.effective_gain();
                let meta = decode_wx_frame(&iq, fs, &self.state.params.wx_params, gain);
                let sig = meta.audio_rms > 0.01 || meta.alert_tone_1050hz;
                self.state.telemetry.signal_lock = sig;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = sig;
                self.state.telemetry.wx_meta = Some(meta);
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::HdRadioFm | AtscMode::HdRadioAm => {
                let fs = 500_000.0f32;
                let mut hd_params = self.state.params.hd_params.clone();
                hd_params.hd_mode = if self.state.params.mode == AtscMode::HdRadioFm {
                    HdRadioMode::FmIboc
                } else {
                    HdRadioMode::AmIboc
                };
                if self.state.active_channel.virtual_minor > 0 {
                    hd_params.program_id = (self.state.active_channel.virtual_minor as u8).saturating_sub(1);
                }
                let iq = synth_iboc_iq(1_024, fs, hd_params.hd_mode);
                let hd_meta = decode_hd_radio_frame(&iq, fs, &hd_params, &self.state.active_channel.callsign);
                self.state.telemetry.signal_lock = hd_meta.digital_lock;
                self.state.telemetry.video_lock = false;
                self.state.telemetry.audio_lock = hd_meta.digital_lock;
                self.state.telemetry.hd_station = Some(hd_meta);
                self.state.telemetry.frames_processed += 1;
                self.state.telemetry.gpu_accelerated = gpu_accelerated;
                return self.state.clone();
            }
            AtscMode::Atsc18Vsb | AtscMode::Atsc3Cofdm => {}
        }

        if self.state.params.capture_mode == CaptureMode::SingleStickAliased {
            let (_tx, rx) = synth_atsc_channel(1_024, 0.35, 0.20);
            let iq: Vec<[f32; 2]> = rx.iter().map(|v| [v[0], v[1]]).collect();
            self.ts_scratch.clear();
            let res = self.single_stick.decode_segment(&iq, &mut self.ts_scratch);
            if res.ts_sync_ok {
                self.state.telemetry.ts_packets_emitted += 1;
            }
            self.state.telemetry.frames_processed += 1;
            self.state.telemetry.q4_residual_before = res.q4_residual_before;
            self.state.telemetry.q4_residual_after = res.q4_residual_after;
            self.state.telemetry.qci_asymmetry = res.qci_asymmetry;
            self.state.telemetry.erasures_flagged = res.erasures_flagged;
            self.state.telemetry.gpu_accelerated = gpu_accelerated;
            let (atsc_lock, _sync_corr) = Self::detect_atsc1_pilot_and_sync(&rx, 3_200_000.0);
            if res.ts_sync_ok {
                self.ts_demux.push_ts_packet(&self.ts_scratch);
            }
            self.state.telemetry.signal_lock =
                atsc_lock && res.q4_residual_after < res.q4_residual_before;
            self.state.telemetry.video_lock =
                self.state.telemetry.signal_lock && self.ts_demux.is_pat_pmt_locked();
            return self.state.clone();
        }

        let (tx, rx) = synth_atsc_channel(4_000, 0.25, 0.15);
        let (ser_gshp, _) = run_gshp_osid_qci(&rx, &tx, self.state.params.gshp_eta);

        let p = Plucker6 {
            p12: [1.0, 0.0],
            p13: [rx[0][0] as f64, rx[0][1] as f64],
            p14: [rx[1][0] as f64, rx[1][1] as f64],
            p23: [rx[0][2] as f64, rx[0][3] as f64],
            p24: [rx[1][2] as f64, rx[1][3] as f64],
            p34: [0.8, 0.2],
        };
        let q = project_q4(p);
        let rb = signals_numerical_adapter::atsc::bench::klein_quadric_residual(p);
        let ra = signals_numerical_adapter::atsc::bench::klein_quadric_residual(q);

        let zp: Vec<[f64; 2]> = rx[..256].iter().map(|v| [v[0] as f64, v[1] as f64]).collect();
        let zm: Vec<[f64; 2]> = rx[..256].iter().map(|v| [v[2] as f64, v[3] as f64]).collect();
        let asym = qci_causal_asymmetry(&zp, &zm, 12);

        self.ts_scratch.clear();
        let dibits = [0u32; 828];
        let ts_ok = self.fec.process_segment(&dibits, &mut self.ts_scratch).is_ok();
        if ts_ok {
            self.state.telemetry.ts_packets_emitted += 1;
            self.ts_demux.push_ts_packet(&self.ts_scratch);
        }

        self.state.telemetry.frames_processed += 1;
        self.state.telemetry.ser_gshp = ser_gshp;
        self.state.telemetry.q4_residual_before = (rb[0] * rb[0] + rb[1] * rb[1]).sqrt();
        self.state.telemetry.q4_residual_after = (ra[0] * ra[0] + ra[1] * ra[1]).sqrt();
        self.state.telemetry.qci_asymmetry = asym;
        self.state.telemetry.gpu_accelerated = gpu_accelerated;
        let (atsc_lock, _sync_corr) = Self::detect_atsc1_pilot_and_sync(&rx, 6_000_000.0);
        self.state.telemetry.signal_lock =
            atsc_lock && self.state.telemetry.q4_residual_after < self.state.telemetry.q4_residual_before;
        self.state.telemetry.video_lock =
            self.state.telemetry.signal_lock && self.ts_demux.is_pat_pmt_locked();
        self.state.clone()
    }
}
