use rusqlite::Connection;
use serde::{Deserialize, Serialize};
use std::path::Path;

use crate::tuner::AtscMode;
use crate::wx::wx_channel_freq_hz;

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StationHistoryEntry {
    pub timestamp_utc: String,
    pub event: String,
    pub snr_db: Option<f32>,
    pub rds_text: Option<String>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StationRecord {
    pub freq_hz: u64,
    pub location: String,
    #[serde(default)]
    pub zip_prefixes: Vec<String>,
    pub channel: String,
    pub mode: AtscMode,
    pub callsign: String,
    pub name: String,
    pub labels: Vec<String>,
    pub comments: String,
    pub history: Vec<StationHistoryEntry>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RegionFilter {
    pub region: String,
    pub zip_code: Option<String>,
    pub modes: Vec<AtscMode>,
}

impl Default for RegionFilter {
    fn default() -> Self {
        Self {
            region: "USA".into(),
            zip_code: None,
            modes: Vec::new(),
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StationDatabase {
    pub schema_version: u32,
    pub stations: Vec<StationRecord>,
}

pub fn mode_to_str(m: AtscMode) -> &'static str {
    match m {
        AtscMode::Atsc18Vsb => "ATSC1",
        AtscMode::Atsc3Cofdm => "ATSC3",
        AtscMode::DvbT => "DVBT",
        AtscMode::DvbT2 => "DVBT2",
        AtscMode::Dab => "DAB",
        AtscMode::DabPlus => "DAB+",
        AtscMode::IsdbT => "ISDBT",
        AtscMode::Dtmb => "DTMB",
        AtscMode::AmRadio => "AM",
        AtscMode::FmRadio => "WFM",
        AtscMode::WxRadio => "NFM",
        AtscMode::HdRadioFm => "HDFM",
        AtscMode::HdRadioAm => "HDAM",
    }
}

pub fn str_to_mode(s: &str) -> AtscMode {
    match s.trim().to_ascii_uppercase().as_str() {
        "ATSC1" | "ATSC" | "8VSB" | "VSB/8" => AtscMode::Atsc18Vsb,
        "ATSC3" | "COFDM" => AtscMode::Atsc3Cofdm,
        "DVBT" | "DVB-T" => AtscMode::DvbT,
        "DVBT2" | "DVB-T2" => AtscMode::DvbT2,
        "DAB" => AtscMode::Dab,
        "DAB+" => AtscMode::DabPlus,
        "ISDBT" | "ISDB-T" => AtscMode::IsdbT,
        "DTMB" => AtscMode::Dtmb,
        "AM" => AtscMode::AmRadio,
        "WFM" | "FM" | "WFM_ST" => AtscMode::FmRadio,
        "NFM" | "FMN" | "WX" => AtscMode::WxRadio,
        "HDFM" => AtscMode::HdRadioFm,
        "HDAM" => AtscMode::HdRadioAm,
        _ => AtscMode::FmRadio,
    }
}

impl Default for StationDatabase {
    fn default() -> Self {
        let mut stations = Vec::new();

        // All 7 NOAA Weather Radio channels (USA-wide, WX3 = WXK46 Knoxville, TN)
        for ch in 1u8..=7 {
            let is_knox = ch == 3;
            stations.push(StationRecord {
                freq_hz: wx_channel_freq_hz(ch),
                location: if is_knox { "Knoxville, TN, USA".into() } else { "USA".into() },
                zip_prefixes: if is_knox { vec!["379".into(), "378".into(), "377".into()] } else { vec![] },
                channel: format!("WX{ch}"),
                mode: AtscMode::WxRadio,
                callsign: if is_knox { "WXK46".into() } else { format!("NOAA-WX{ch}") },
                name: format!("NOAA Weather Radio WX{ch}"),
                labels: vec!["wx".into(), "same".into(), "noaa".into(), "usa".into()],
                comments: if is_knox { "Knoxville WXK46 1050Hz+SAME".into() } else { "1050Hz+SAME".into() },
                history: Vec::new(),
            });
        }

        // Knoxville, TN (379xx) ATSC TV, FM/RBDS, HD Radio, AM stations
        let knoxville: &[(&str, u64, AtscMode, &str, &str, &[&str], &str)] = &[
            ("6.1", 545_000_000, AtscMode::Atsc18Vsb, "WATE", "WATE-TV (ABC)", &["atsc1", "tv", "knoxville"], "RF Ch 26"),
            ("8.1", 569_000_000, AtscMode::Atsc18Vsb, "WVLT", "WVLT-TV (CBS)", &["atsc1", "tv", "knoxville"], "RF Ch 30"),
            ("10.1", 195_000_000, AtscMode::Atsc18Vsb, "WBIR", "WBIR-TV (NBC)", &["atsc1", "tv", "vhf"], "RF Ch 10"),
            ("15.1", 563_000_000, AtscMode::Atsc18Vsb, "WKOP", "WKOP-TV (PBS)", &["atsc1", "tv", "pbs"], "RF Ch 29"),
            ("43.1", 479_000_000, AtscMode::Atsc3Cofdm, "WTNZ", "WTNZ (FOX ATSC 3.0)", &["atsc3", "tv", "knoxville"], "RF Ch 15"),
            ("91.9", 91_900_000, AtscMode::FmRadio, "WUOT", "WUOT-FM Public Radio", &["fm", "rds", "npr"], "Univ of Tennessee"),
            ("98.7", 98_700_000, AtscMode::FmRadio, "WOKI", "WOKI-FM NewsTalk", &["fm", "rds", "talk"], "Knoxville FM"),
            ("102.1", 102_100_000, AtscMode::HdRadioFm, "WWST", "WWST Star 102.1 HD", &["hd", "fm", "rds"], "HD1/HD2"),
            ("103.5", 103_500_000, AtscMode::FmRadio, "WIMZ", "WIMZ Classic Rock", &["fm", "rds", "rock"], "Knoxville FM"),
            ("107.7", 107_700_000, AtscMode::FmRadio, "WIVK", "WIVK-FM Country", &["fm", "rds", "country"], "Knoxville FM"),
            ("850", 850_000, AtscMode::AmRadio, "WVLZ", "WVLZ-AM Knoxville", &["am", "talk"], "850 kHz AM"),
            ("990", 990_000, AtscMode::AmRadio, "WNML", "WNML-AM Sports", &["am", "sports"], "990 kHz AM"),
        ];
        for &(ch, freq_hz, mode, callsign, name, labels, comments) in knoxville {
            stations.push(StationRecord {
                freq_hz,
                location: "Knoxville, TN, USA".into(),
                zip_prefixes: vec!["379".into(), "378".into(), "377".into()],
                channel: ch.into(),
                mode,
                callsign: callsign.into(),
                name: name.into(),
                labels: labels.iter().map(|s| (*s).to_string()).collect(),
                comments: comments.into(),
                history: Vec::new(),
            });
        }

        // International presets (EU DVB-T/T2 & DAB+, JP ISDB-T, CN DTMB)
        let intl: &[(&str, &str, u64, AtscMode, &str, &str, &str)] = &[
            ("EU", "21.1", 474_000_000, AtscMode::DvbT, "DVBT-21", "DVB-T UHF Ch 21", "ETSI EN 300 744"),
            ("EU", "32.1", 562_000_000, AtscMode::DvbT2, "DVBT2-32", "DVB-T2 UHF Ch 32", "ETSI EN 302 755"),
            ("EU", "12B", 225_648_000, AtscMode::DabPlus, "DAB-12B", "DAB+ Ensemble 12B", "ETSI TS 102 563"),
            ("JP", "27.1", 557_142_857, AtscMode::IsdbT, "ISDB-27", "ISDB-T Ch 27", "ARIB STD-B31"),
            ("CN", "22.1", 546_000_000, AtscMode::Dtmb, "DTMB-22", "DTMB Ch 22", "GB 20600-2006"),
        ];
        for &(loc, ch, freq_hz, mode, callsign, name, comments) in intl {
            stations.push(StationRecord {
                freq_hz,
                location: loc.into(),
                zip_prefixes: Vec::new(),
                channel: ch.into(),
                mode,
                callsign: callsign.into(),
                name: name.into(),
                labels: vec![loc.to_ascii_lowercase()],
                comments: comments.into(),
                history: Vec::new(),
            });
        }

        Self {
            schema_version: 1,
            stations,
        }
    }
}

impl StationDatabase {
    pub fn latest_snr_db(&self, freq_hz: u64) -> Option<f32> {
        self.stations
            .iter()
            .find(|s| s.freq_hz == freq_hz)
            .and_then(|s| s.history.iter().rev().find_map(|h| h.snr_db))
    }

    pub fn record_scan_result(
        &mut self,
        freq_hz: u64,
        snr_db: f32,
        rds_text: Option<String>,
        event: &str,
    ) {
        if let Some(st) = self.stations.iter_mut().find(|s| s.freq_hz == freq_hz) {
            st.history.push(StationHistoryEntry {
                timestamp_utc: "auto-scan".into(),
                event: event.into(),
                snr_db: Some(snr_db),
                rds_text,
            });
        }
    }

    pub fn load_json_file(path: &Path) -> Result<Self, String> {
        let text = std::fs::read_to_string(path).map_err(|e| e.to_string())?;
        serde_json::from_str(&text).map_err(|e| e.to_string())
    }

    pub fn save_json_file(&self, path: &Path) -> Result<(), String> {
        let json = serde_json::to_string_pretty(self).map_err(|e| e.to_string())?;
        std::fs::write(path, json).map_err(|e| e.to_string())
    }

    pub fn lookup_by_freq(&self, freq_hz: u64, tolerance_hz: u64) -> Option<&StationRecord> {
        self.stations
            .iter()
            .find(|s| s.freq_hz.abs_diff(freq_hz) <= tolerance_hz)
    }

    /// Filter stations by region (e.g. "USA", "Knoxville, TN"), zip code (e.g. "37902"),
    /// and one or more modulation modes.
    pub fn filter_stations(&self, filter: &RegionFilter) -> Vec<StationRecord> {
        let reg_q = filter.region.trim().to_ascii_lowercase();
        let zip_q = filter.zip_code.as_deref().map(str::trim).unwrap_or("");
        self.stations
            .iter()
            .filter(|s| {
                let mode_ok = filter.modes.is_empty() || filter.modes.contains(&s.mode);
                if !mode_ok {
                    return false;
                }
                let zip_ok = if zip_q.is_empty() {
                    true
                } else if s.zip_prefixes.is_empty() {
                    s.location.to_ascii_lowercase().contains("usa")
                } else {
                    s.zip_prefixes.iter().any(|p| zip_q.starts_with(p))
                };
                if !zip_ok {
                    return false;
                }
                if reg_q.is_empty() {
                    true
                } else {
                    let loc_l = s.location.to_ascii_lowercase();
                    loc_l.contains(&reg_q) || (reg_q.contains("knoxville") && loc_l == "usa")
                }
            })
            .cloned()
            .collect()
    }

    pub fn upsert(&mut self, record: StationRecord) {
        if let Some(existing) = self
            .stations
            .iter_mut()
            .find(|s| s.freq_hz == record.freq_hz && s.location == record.location)
        {
            let mut merged_history = existing.history.clone();
            merged_history.extend(record.history);
            *existing = StationRecord {
                history: merged_history,
                ..record
            };
        } else {
            self.stations.push(record);
        }
    }

    pub fn record_history(&mut self, freq_hz: u64, entry: StationHistoryEntry) {
        if let Some(st) = self.stations.iter_mut().find(|s| s.freq_hz == freq_hz) {
            st.history.push(entry);
        }
    }

    /// Export to standard CHIRP CSV format.
    pub fn export_chirp_csv(&self) -> String {
        let mut out = String::from("Location,Name,Frequency,Duplex,Offset,Tone,rToneFreq,cToneFreq,DtcsCode,DtcsPolarity,Mode,TStep,Skip,Comment,URCALL,RPT1CALL,RPT2CALL\n");
        for (idx, s) in self.stations.iter().enumerate() {
            let freq_mhz = (s.freq_hz as f64) / 1e6;
            let comment = format!(
                "[{}] {} | {}",
                s.location.replace(',', ";"),
                s.callsign,
                s.comments.replace(',', ";")
            );
            out.push_str(&format!(
                "{},{},{:.6},,0.000000,,88.5,88.5,023,NN,{},5.00,,{},,,\n",
                idx + 1,
                s.name.replace(',', " "),
                freq_mhz,
                mode_to_str(s.mode),
                comment.trim(),
            ));
        }
        out
    }

    /// Import standard CHIRP CSV rows into the database.
    pub fn import_chirp_csv(&mut self, csv_text: &str, location: &str) -> usize {
        let mut count = 0usize;
        for (i, line) in csv_text.lines().enumerate() {
            let line = line.trim();
            if line.is_empty() || (i == 0 && line.starts_with("Location,")) {
                continue;
            }
            let cols: Vec<&str> = line.split(',').collect();
            if cols.len() < 11 {
                continue;
            }
            let Ok(freq_mhz) = cols[2].trim().parse::<f64>() else {
                continue;
            };
            let name = cols[1].trim().to_string();
            let mode = str_to_mode(cols[10]);
            let comment = cols.get(13).map(|s| s.trim()).unwrap_or("").to_string();
            let callsign = name.split_whitespace().next().unwrap_or("CHIRP").to_string();
            self.upsert(StationRecord {
                freq_hz: (freq_mhz * 1e6).round() as u64,
                location: location.to_string(),
                zip_prefixes: Vec::new(),
                channel: cols[0].trim().to_string(),
                mode,
                callsign,
                name,
                labels: vec!["chirp".into()],
                comments: comment,
                history: Vec::new(),
            });
            count += 1;
        }
        count
    }

    /// Export to GQRX `bookmarks.csv` format (`Frequency; Name; Modulation; Bandwidth; Tags`).
    pub fn export_gqrx_csv(&self) -> String {
        let mut out = String::from("# Tag name; color\n# Frequency; Name; Modulation; Bandwidth; Tags\n");
        for s in &self.stations {
            let bw = match s.mode {
                AtscMode::FmRadio => 200_000,
                AtscMode::WxRadio => 16_000,
                AtscMode::AmRadio => 10_000,
                AtscMode::Dab | AtscMode::DabPlus => 1_536_000,
                _ => 6_000_000,
            };
            let tags = if s.labels.is_empty() {
                s.location.clone()
            } else {
                s.labels.join(", ")
            };
            out.push_str(&format!(
                "{}; {}; {}; {}; {}\n",
                s.freq_hz,
                s.name.replace(';', ","),
                mode_to_str(s.mode),
                bw,
                tags.replace(';', ",")
            ));
        }
        out
    }

    /// Import GQRX `bookmarks.csv` rows into the database.
    pub fn import_gqrx_csv(&mut self, csv_text: &str, location: &str) -> usize {
        let mut count = 0usize;
        for line in csv_text.lines() {
            let line = line.trim();
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            let cols: Vec<&str> = line.split(';').collect();
            if cols.len() < 4 {
                continue;
            }
            let Ok(freq_hz) = cols[0].trim().parse::<u64>() else {
                continue;
            };
            let name = cols[1].trim().to_string();
            let mode = str_to_mode(cols[2]);
            let labels: Vec<String> = cols
                .get(4)
                .map(|t| t.split(',').map(|x| x.trim().to_string()).filter(|x| !x.is_empty()).collect())
                .unwrap_or_default();
            let callsign = name.split_whitespace().next().unwrap_or("GQRX").to_string();
            self.upsert(StationRecord {
                freq_hz,
                location: location.to_string(),
                zip_prefixes: Vec::new(),
                channel: format!("{:.1}", freq_hz as f64 / 1e6),
                mode,
                callsign,
                name,
                labels,
                comments: "Imported from GQRX bookmarks.csv".into(),
                history: Vec::new(),
            });
            count += 1;
        }
        count
    }

    /// Export digital TV multiplexes to LinuxTV `dvbv5` (`channels.conf`) format.
    pub fn export_dvbv5_conf(&self) -> String {
        let mut out = String::new();
        for s in &self.stations {
            let sys = match s.mode {
                AtscMode::Atsc18Vsb | AtscMode::Atsc3Cofdm => "ATSC",
                AtscMode::DvbT => "DVBT",
                AtscMode::DvbT2 => "DVBT2",
                AtscMode::IsdbT => "ISDBT",
                AtscMode::Dtmb => "DTMB",
                _ => continue,
            };
            out.push_str(&format!(
                "[{}]\n\tSERVICE_ID = {}\n\tDELIVERY_SYSTEM = {}\n\tFREQUENCY = {}\n\tMODULATION = {}\n\n",
                s.callsign,
                s.channel,
                sys,
                s.freq_hz,
                mode_to_str(s.mode)
            ));
        }
        out
    }

    /// Import LinuxTV `dvbv5` (`channels.conf`) blocks into the database.
    pub fn import_dvbv5_conf(&mut self, conf_text: &str, location: &str) -> usize {
        let mut count = 0usize;
        let mut cur_name: Option<String> = None;
        let mut cur_freq: Option<u64> = None;
        let mut cur_sys = String::from("ATSC");

        let flush = |db: &mut Self, name: Option<String>, freq: Option<u64>, sys: &str| -> bool {
            if let (Some(n), Some(f)) = (name, freq) {
                db.upsert(StationRecord {
                    freq_hz: f,
                    location: location.to_string(),
                    zip_prefixes: Vec::new(),
                    channel: n.clone(),
                    mode: str_to_mode(sys),
                    callsign: n.clone(),
                    name: n,
                    labels: vec!["dvbv5".into()],
                    comments: format!("DELIVERY_SYSTEM={sys}"),
                    history: Vec::new(),
                });
                true
            } else {
                false
            }
        };

        for line in conf_text.lines() {
            let t = line.trim();
            if t.is_empty() || t.starts_with('#') {
                continue;
            }
            if t.starts_with('[') && t.ends_with(']') {
                if flush(self, cur_name.take(), cur_freq.take(), &cur_sys) {
                    count += 1;
                }
                cur_name = Some(t[1..t.len() - 1].to_string());
                cur_sys = String::from("ATSC");
            } else if let Some((k, v)) = t.split_once('=') {
                let key = k.trim().to_ascii_uppercase();
                let val = v.trim();
                match key.as_str() {
                    "FREQUENCY" => cur_freq = val.parse::<u64>().ok(),
                    "DELIVERY_SYSTEM" => cur_sys = val.to_string(),
                    _ => {}
                }
            }
        }
        if flush(self, cur_name, cur_freq, &cur_sys) {
            count += 1;
        }
        count
    }

    /// Save stations and reception history to a SQLite database (`stations` + `station_history`).
    pub fn save_sqlite(&self, path: &Path) -> Result<(), String> {
        let conn = Connection::open(path).map_err(|e| e.to_string())?;
        conn.execute_batch(
            "CREATE TABLE IF NOT EXISTS stations (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                freq_hz INTEGER NOT NULL,
                location TEXT NOT NULL,
                channel TEXT NOT NULL,
                mode TEXT NOT NULL,
                callsign TEXT NOT NULL,
                name TEXT NOT NULL,
                labels_json TEXT NOT NULL,
                zip_json TEXT NOT NULL,
                comments TEXT NOT NULL,
                UNIQUE(freq_hz, location)
            );
            CREATE TABLE IF NOT EXISTS station_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                freq_hz INTEGER NOT NULL,
                timestamp_utc TEXT NOT NULL,
                event TEXT NOT NULL,
                snr_db REAL,
                rds_text TEXT
            );",
        )
        .map_err(|e| e.to_string())?;

        for s in &self.stations {
            let labels_json = serde_json::to_string(&s.labels).unwrap_or_else(|_| "[]".into());
            let zip_json = serde_json::to_string(&s.zip_prefixes).unwrap_or_else(|_| "[]".into());
            conn.execute(
                "INSERT OR REPLACE INTO stations (freq_hz, location, channel, mode, callsign, name, labels_json, zip_json, comments)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)",
                rusqlite::params![
                    s.freq_hz as i64,
                    s.location,
                    s.channel,
                    mode_to_str(s.mode),
                    s.callsign,
                    s.name,
                    labels_json,
                    zip_json,
                    s.comments
                ],
            )
            .map_err(|e| e.to_string())?;

            for h in &s.history {
                conn.execute(
                    "INSERT INTO station_history (freq_hz, timestamp_utc, event, snr_db, rds_text)
                     VALUES (?1, ?2, ?3, ?4, ?5)",
                    rusqlite::params![s.freq_hz as i64, h.timestamp_utc, h.event, h.snr_db, h.rds_text],
                )
                .map_err(|e| e.to_string())?;
            }
        }
        Ok(())
    }

    /// Load stations and reception history from a SQLite database.
    pub fn load_sqlite(path: &Path) -> Result<Self, String> {
        let conn = Connection::open(path).map_err(|e| e.to_string())?;
        let mut stmt = conn
            .prepare("SELECT freq_hz, location, channel, mode, callsign, name, labels_json, zip_json, comments FROM stations")
            .map_err(|e| e.to_string())?;
        let rows = stmt
            .query_map([], |row| {
                let freq_hz = row.get::<_, i64>(0)? as u64;
                let location: String = row.get(1)?;
                let channel: String = row.get(2)?;
                let mode_str: String = row.get(3)?;
                let callsign: String = row.get(4)?;
                let name: String = row.get(5)?;
                let labels_json: String = row.get(6)?;
                let zip_json: String = row.get(7)?;
                let comments: String = row.get(8)?;
                Ok(StationRecord {
                    freq_hz,
                    location,
                    zip_prefixes: serde_json::from_str(&zip_json).unwrap_or_default(),
                    channel,
                    mode: str_to_mode(&mode_str),
                    callsign,
                    name,
                    labels: serde_json::from_str(&labels_json).unwrap_or_default(),
                    comments,
                    history: Vec::new(),
                })
            })
            .map_err(|e| e.to_string())?;

        let mut stations = Vec::new();
        for r in rows {
            stations.push(r.map_err(|e| e.to_string())?);
        }
        Ok(Self {
            schema_version: 1,
            stations,
        })
    }
}
