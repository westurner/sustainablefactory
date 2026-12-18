use serde::{Deserialize, Serialize};

use crate::local_sdr::probe_local_sdr_tools;
use crate::logging::{parse_log_level, set_log_level};
use crate::station_db::{StationHistoryEntry, StationRecord};
use crate::tauri_cmds::{
    cmd_get_tuner_state, cmd_list_stations, cmd_scan_channels, cmd_scan_rds,
    cmd_set_tuner_params, cmd_set_volume, cmd_toggle_mute, cmd_tune_channel, cmd_upsert_station,
    RdsScanParams, SharedTunerApp, TuneChannelRequest, VolumeRequest,
};
use crate::tuner::AtscMode;

#[derive(Clone, Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalRequest {
    pub command: String,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalResponse {
    pub ok: bool,
    pub output: String,
    pub clear: bool,
}

pub async fn execute_slash_command(app: &SharedTunerApp, raw: &str) -> TerminalResponse {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return TerminalResponse {
            ok: true,
            output: String::new(),
            clear: false,
        };
    }

    let parts: Vec<&str> = trimmed.split_whitespace().collect();
    let cmd = parts[0].to_ascii_lowercase();

    match cmd.as_str() {
        "/help" => TerminalResponse {
            ok: true,
            output: [
                "Available /slash-commands:",
                "  /help                         Show this help",
                "  /status                       Show active channel, mode, volume, telemetry",
                "  /tune <rf> [major.minor]      Tune to RF channel (e.g. /tune 19 19.1)",
                "  /scan                         Scan ATSC/Radio channels",
                "  /scan-rds                     Scan FM stations for RBDS/RDS text",
                "  /vol <0..100>                 Set volume percentage (0-100)",
                "  /mute                         Toggle audio mute",
                "  /mode <mode>                  Set mode (atsc1|atsc3|dvb-t|dvb-t2|dab|dab+|isdb-t|dtmb|am|fm|wx|hd-fm|hd-am)",
                "  /db list | lookup <mhz>       Inspect location/channel/frequency station database",
                "  /local-sdr                    Probe local USB SDR tools (rtl_sdr / rtl_tcp / SoapySDR)",
                "  /log <level>                  Set log level (error|warn|info|debug|trace)",
                "  /clear                        Clear terminal output",
            ]
            .join("\n"),
            clear: false,
        },
        "/local-sdr" => {
            let p = probe_local_sdr_tools();
            TerminalResponse {
                ok: true,
                output: format!(
                    "LocalUSB Probe: native_usb={} (devices={:?}) | rtl_sdr={} | rtl_tcp={} | soapy_feature={} | SoapySDRUtil={} | recommended={}",
                    p.native_usb_supported,
                    p.native_usb_devices,
                    p.rtl_sdr_available,
                    p.rtl_tcp_available,
                    p.soapy_feature_enabled,
                    p.soapy_util_available,
                    p.recommended_backend
                ),
                clear: false,
            }
        }
        "/clear" => TerminalResponse {
            ok: true,
            output: String::new(),
            clear: true,
        },
        "/status" => {
            let st = cmd_get_tuner_state(app).await;
            TerminalResponse {
                ok: true,
                output: format!(
                    "Channel: {}.{} {} (RF {}, {:.3} MHz) | Mode: {:?} | Capture: {:?} | Vol: {:.0}% (muted={}) | Frames: {}",
                    st.active_channel.virtual_major,
                    st.active_channel.virtual_minor,
                    st.active_channel.callsign,
                    st.active_channel.rf_channel,
                    st.params.center_freq_hz as f64 / 1e6,
                    st.params.mode,
                    st.params.capture_mode,
                    st.volume.volume * 100.0,
                    st.volume.muted,
                    st.telemetry.frames_processed
                ),
                clear: false,
            }
        }
        "/tune" => {
            let Some(rf) = parts.get(1).and_then(|s| s.parse::<u16>().ok()) else {
                return TerminalResponse {
                    ok: false,
                    output: "Usage: /tune <rf_channel> [major.minor]".into(),
                    clear: false,
                };
            };
            let (maj, min) = if let Some(v) = parts.get(2) {
                if let Some((a, b)) = v.split_once('.') {
                    (a.parse::<u16>().ok(), b.parse::<u16>().ok())
                } else {
                    (v.parse::<u16>().ok(), None)
                }
            } else {
                (None, None)
            };
            let st = cmd_tune_channel(
                app,
                TuneChannelRequest {
                    rf_channel: rf,
                    virtual_major: maj,
                    virtual_minor: min,
                },
            )
            .await;
            TerminalResponse {
                ok: true,
                output: format!(
                    "Tuned to {}.{} {} ({:.3} MHz)",
                    st.active_channel.virtual_major,
                    st.active_channel.virtual_minor,
                    st.active_channel.callsign,
                    st.params.center_freq_hz as f64 / 1e6
                ),
                clear: false,
            }
        }
        "/scan" => {
            let st = cmd_scan_channels(app).await;
            let locked = st.channels.iter().filter(|c| c.locked).count();
            TerminalResponse {
                ok: true,
                output: format!("Channel scan complete: {locked}/{} channels locked", st.channels.len()),
                clear: false,
            }
        }
        "/scan-rds" => {
            let entries = cmd_scan_rds(app, RdsScanParams::default()).await;
            let summary: Vec<String> = entries
                .iter()
                .map(|e| format!("{:.1} MHz [{}] \"{}\" ({} prev)", e.freq_mhz, e.callsign, e.current_rt, e.history_rt.len()))
                .collect();
            TerminalResponse {
                ok: true,
                output: format!("RDS scan ({} stations):\n  {}", entries.len(), summary.join("\n  ")),
                clear: false,
            }
        }
        "/vol" => {
            let Some(pct) = parts.get(1).and_then(|s| s.parse::<f32>().ok()) else {
                return TerminalResponse {
                    ok: false,
                    output: "Usage: /vol <0..100>".into(),
                    clear: false,
                };
            };
            let resp = cmd_set_volume(app, VolumeRequest { volume: pct / 100.0 }).await;
            TerminalResponse {
                ok: true,
                output: format!("Volume set to {:.0}% (effective={:.2})", resp.volume.volume * 100.0, resp.effective_gain),
                clear: false,
            }
        }
        "/mute" => {
            let resp = cmd_toggle_mute(app).await;
            TerminalResponse {
                ok: true,
                output: format!("Muted={}", resp.volume.muted),
                clear: false,
            }
        }
        "/mode" => {
            let Some(m) = parts.get(1).map(|s| s.to_ascii_lowercase()) else {
                return TerminalResponse {
                    ok: false,
                    output: "Usage: /mode <atsc1|atsc3|dvb-t|dvb-t2|dab|dab+|isdb-t|dtmb|am|fm|wx|hd-fm|hd-am>".into(),
                    clear: false,
                };
            };
            let mode = match m.as_str() {
                "atsc1" => AtscMode::Atsc18Vsb,
                "atsc3" => AtscMode::Atsc3Cofdm,
                "dvb-t" | "dvbt" => AtscMode::DvbT,
                "dvb-t2" | "dvbt2" => AtscMode::DvbT2,
                "dab" => AtscMode::Dab,
                "dab+" | "dabplus" => AtscMode::DabPlus,
                "isdb-t" | "isdbt" => AtscMode::IsdbT,
                "dtmb" => AtscMode::Dtmb,
                "am" => AtscMode::AmRadio,
                "fm" => AtscMode::FmRadio,
                "wx" => AtscMode::WxRadio,
                "hd-fm" => AtscMode::HdRadioFm,
                "hd-am" => AtscMode::HdRadioAm,
                _ => {
                    return TerminalResponse {
                        ok: false,
                        output: format!("Unknown mode '{m}'"),
                        clear: false,
                    };
                }
            };
            let mut params = cmd_get_tuner_state(app).await.params;
            params.mode = mode;
            cmd_set_tuner_params(app, params).await;
            TerminalResponse {
                ok: true,
                output: format!("Mode set to {:?}", mode),
                clear: false,
            }
        }
        "/log" => {
            let Some(lvl) = parts.get(1).and_then(|s| parse_log_level(s)) else {
                return TerminalResponse {
                    ok: false,
                    output: "Usage: /log <error|warn|info|debug|trace>".into(),
                    clear: false,
                };
            };
            set_log_level(lvl);
            TerminalResponse {
                ok: true,
                output: format!("Log level set to {:?}", lvl),
                clear: false,
            }
        }
        "/db" => {
            let sub = parts.get(1).copied().unwrap_or("list");
            match sub {
                "list" => {
                    let stations = cmd_list_stations(app).await;
                    let lines: Vec<String> = stations
                        .iter()
                        .map(|s| {
                            format!(
                                "{:.3} MHz [{}] ch={} {} ({}) labels=[{}]",
                                s.freq_hz as f64 / 1e6,
                                s.location,
                                s.channel,
                                s.callsign,
                                s.name,
                                s.labels.join(",")
                            )
                        })
                        .collect();
                    TerminalResponse {
                        ok: true,
                        output: format!("Station DB ({} entries):\n  {}", stations.len(), lines.join("\n  ")),
                        clear: false,
                    }
                }
                "lookup" => {
                    let Some(mhz) = parts.get(2).and_then(|v| v.parse::<f64>().ok()) else {
                        return TerminalResponse {
                            ok: false,
                            output: "Usage: /db lookup <freq_mhz>".into(),
                            clear: false,
                        };
                    };
                    let hz = (mhz * 1e6).round() as u64;
                    let st = cmd_get_tuner_state(app).await;
                    if let Some(rec) = st.station_db.lookup_by_freq(hz, 25_000) {
                        TerminalResponse {
                            ok: true,
                            output: format!(
                                "{:.3} MHz -> {} ({}) loc={} labels=[{}] comment=\"{}\"",
                                rec.freq_hz as f64 / 1e6,
                                rec.callsign,
                                rec.name,
                                rec.location,
                                rec.labels.join(","),
                                rec.comments
                            ),
                            clear: false,
                        }
                    } else {
                        TerminalResponse {
                            ok: false,
                            output: format!("No station found near {mhz:.3} MHz"),
                            clear: false,
                        }
                    }
                }
                "add" => {
                    let Some(mhz) = parts.get(2).and_then(|v| v.parse::<f64>().ok()) else {
                        return TerminalResponse {
                            ok: false,
                            output: "Usage: /db add <freq_mhz> <callsign> <name>".into(),
                            clear: false,
                        };
                    };
                    let callsign = parts.get(3).copied().unwrap_or("UNKN").to_string();
                    let name = if parts.len() > 4 {
                        parts[4..].join(" ")
                    } else {
                        callsign.clone()
                    };
                    let rec = StationRecord {
                        freq_hz: (mhz * 1e6).round() as u64,
                        location: "Custom".into(),
                        zip_prefixes: Vec::new(),
                        channel: format!("{mhz:.1}"),
                        mode: AtscMode::FmRadio,
                        callsign: callsign.clone(),
                        name: name.clone(),
                        labels: vec!["user".into()],
                        comments: "Added via terminal".into(),
                        history: vec![StationHistoryEntry {
                            timestamp_utc: "manual".into(),
                            event: "created".into(),
                            snr_db: None,
                            rds_text: None,
                        }],
                    };
                    cmd_upsert_station(app, rec).await;
                    TerminalResponse {
                        ok: true,
                        output: format!("Saved {callsign} ({name}) at {mhz:.3} MHz"),
                        clear: false,
                    }
                }
                _ => TerminalResponse {
                    ok: false,
                    output: "Usage: /db list | /db lookup <mhz> | /db add <mhz> <callsign> <name>".into(),
                    clear: false,
                },
            }
        }
        _ => TerminalResponse {
            ok: false,
            output: format!("Unknown command '{cmd}'. Type /help for available commands."),
            clear: false,
        },
    }
}
