#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum ElementaryStreamKind {
    Mpeg2Video,
    H264Video,
    HevcVideo,
    Ac3Audio,
    MpegAudio,
    Other(u8),
}

impl ElementaryStreamKind {
    pub fn from_stream_type(st: u8) -> Self {
        match st {
            0x01 | 0x02 => Self::Mpeg2Video,
            0x1B => Self::H264Video,
            0x24 => Self::HevcVideo,
            0x81 => Self::Ac3Audio,
            0x03 | 0x04 => Self::MpegAudio,
            other => Self::Other(other),
        }
    }

    pub fn is_video(self) -> bool {
        matches!(self, Self::Mpeg2Video | Self::H264Video | Self::HevcVideo)
    }
}

#[derive(Clone, Debug, Default)]
pub struct TsDemuxer {
    pub pmt_pid: Option<u16>,
    pub video_pid: Option<u16>,
    pub video_stream_type: u8,
    pub audio_pid: Option<u16>,
    pub pat_locked: bool,
    pub pmt_locked: bool,
    pub pes_access_units_emitted: u64,
    pes_buf: Vec<u8>,
}

impl TsDemuxer {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn reset(&mut self) {
        *self = Self::default();
    }

    pub fn is_pat_pmt_locked(&self) -> bool {
        self.pat_locked && self.pmt_locked && self.video_pid.is_some()
    }

    /// Feed one 188-byte MPEG-2 TS packet. Returns `Some((stream_type, access_unit))`
    /// when a complete PES video payload is flushed.
    pub fn push_ts_packet(&mut self, pkt: &[u8]) -> Option<(u8, Vec<u8>)> {
        if pkt.len() < 188 || pkt[0] != 0x47 {
            return None;
        }
        let pusi = (pkt[1] & 0x40) != 0;
        let pid = (u16::from(pkt[1] & 0x1F) << 8) | u16::from(pkt[2]);
        let afc = (pkt[3] >> 4) & 0x03;
        if afc == 0 || afc == 2 {
            return None; // no payload
        }
        let mut offset = 4usize;
        if afc == 3 {
            let ad_len = usize::from(pkt[4]);
            offset = 5 + ad_len;
        }
        if offset >= 188 {
            return None;
        }
        let payload = &pkt[offset..188];

        if pid == 0x0000 {
            self.parse_pat(payload, pusi);
            return None;
        }
        if Some(pid) == self.pmt_pid {
            self.parse_pmt(payload, pusi);
            return None;
        }
        if Some(pid) == self.video_pid {
            return self.push_video_pes(payload, pusi);
        }
        None
    }

    fn parse_pat(&mut self, payload: &[u8], pusi: bool) {
        let start = if pusi { 1 + usize::from(*payload.first().unwrap_or(&0)) } else { 0 };
        if start + 12 > payload.len() || payload[start] != 0x00 {
            return;
        }
        let sec_len = ((usize::from(payload[start + 1] & 0x0F)) << 8) | usize::from(payload[start + 2]);
        let end = (start + 3 + sec_len).saturating_sub(4).min(payload.len());
        let mut pos = start + 8;
        while pos + 4 <= end {
            let prog_num = (u16::from(payload[pos]) << 8) | u16::from(payload[pos + 1]);
            let pmt = (u16::from(payload[pos + 2] & 0x1F) << 8) | u16::from(payload[pos + 3]);
            if prog_num != 0 {
                self.pmt_pid = Some(pmt);
                self.pat_locked = true;
                break;
            }
            pos += 4;
        }
    }

    fn parse_pmt(&mut self, payload: &[u8], pusi: bool) {
        let start = if pusi { 1 + usize::from(*payload.first().unwrap_or(&0)) } else { 0 };
        if start + 12 > payload.len() || payload[start] != 0x02 {
            return;
        }
        let sec_len = ((usize::from(payload[start + 1] & 0x0F)) << 8) | usize::from(payload[start + 2]);
        let end = (start + 3 + sec_len).saturating_sub(4).min(payload.len());
        let prog_info_len = ((usize::from(payload[start + 10] & 0x0F)) << 8) | usize::from(payload[start + 11]);
        let mut pos = start + 12 + prog_info_len;
        while pos + 5 <= end {
            let st = payload[pos];
            let es_pid = (u16::from(payload[pos + 1] & 0x1F) << 8) | u16::from(payload[pos + 2]);
            let es_info_len = ((usize::from(payload[pos + 3] & 0x0F)) << 8) | usize::from(payload[pos + 4]);
            let kind = ElementaryStreamKind::from_stream_type(st);
            if kind.is_video() && self.video_pid.is_none() {
                self.video_pid = Some(es_pid);
                self.video_stream_type = st;
                self.pmt_locked = true;
            } else if matches!(kind, ElementaryStreamKind::Ac3Audio | ElementaryStreamKind::MpegAudio)
                && self.audio_pid.is_none()
            {
                self.audio_pid = Some(es_pid);
            }
            pos += 5 + es_info_len;
        }
    }

    fn push_video_pes(&mut self, payload: &[u8], pusi: bool) -> Option<(u8, Vec<u8>)> {
        let mut flushed = None;
        if pusi {
            if !self.pes_buf.is_empty() {
                flushed = Self::extract_pes_elementary(&self.pes_buf)
                    .map(|au| (self.video_stream_type, au));
                if flushed.is_some() {
                    self.pes_access_units_emitted += 1;
                }
                self.pes_buf.clear();
            }
            self.pes_buf.extend_from_slice(payload);
        } else if !self.pes_buf.is_empty() {
            self.pes_buf.extend_from_slice(payload);
        }
        flushed
    }

    /// Flush any buffered PES access unit (e.g. at end of stream or single-packet test).
    pub fn flush_video_pes(&mut self) -> Option<(u8, Vec<u8>)> {
        if self.pes_buf.is_empty() {
            return None;
        }
        let out = Self::extract_pes_elementary(&self.pes_buf)
            .map(|au| (self.video_stream_type, au));
        if out.is_some() {
            self.pes_access_units_emitted += 1;
        }
        self.pes_buf.clear();
        out
    }

    fn extract_pes_elementary(pes: &[u8]) -> Option<Vec<u8>> {
        if pes.len() < 9 || pes[0] != 0x00 || pes[1] != 0x00 || pes[2] != 0x01 {
            return None;
        }
        let hdr_data_len = usize::from(pes[8]);
        let start = 9 + hdr_data_len;
        if start >= pes.len() {
            return None;
        }
        Some(pes[start..].to_vec())
    }
}

/// Build synthetic PAT + PMT + Video PES TS packets for testing demuxing.
pub fn synth_pat_pmt_pes_ts_packets(es_payload: &[u8]) -> Vec<[u8; 188]> {
    let mut pat = [0xFFu8; 188];
    pat[0] = 0x47;
    pat[1] = 0x40;
    pat[2] = 0x00;
    pat[3] = 0x10;
    pat[4] = 0x00; // pointer_field
    pat[5] = 0x00; // table_id PAT
    pat[6] = 0xB0;
    pat[7] = 13; // section_length = 13 (9 + 4 CRC)
    pat[8] = 0x00;
    pat[9] = 0x01;
    pat[10] = 0xC1;
    pat[11] = 0x00;
    pat[12] = 0x00;
    pat[13] = 0x00;
    pat[14] = 0x01; // program_number = 1
    pat[15] = 0xE1;
    pat[16] = 0x00; // PMT PID = 0x0100

    let mut pmt = [0xFFu8; 188];
    pmt[0] = 0x47;
    pmt[1] = 0x41;
    pmt[2] = 0x00; // PID = 0x0100
    pmt[3] = 0x10;
    pmt[4] = 0x00;
    pmt[5] = 0x02; // table_id PMT
    pmt[6] = 0xB0;
    pmt[7] = 23; // section_length
    pmt[8] = 0x00;
    pmt[9] = 0x01;
    pmt[10] = 0xC1;
    pmt[11] = 0x00;
    pmt[12] = 0x00;
    pmt[13] = 0xE0;
    pmt[14] = 0x31; // PCR PID 0x0031
    pmt[15] = 0xF0;
    pmt[16] = 0x00; // program_info_length = 0
    // Stream 1: MPEG-2 Video (0x02) on PID 0x0031
    pmt[17] = 0x02;
    pmt[18] = 0xE0;
    pmt[19] = 0x31;
    pmt[20] = 0xF0;
    pmt[21] = 0x00;
    // Stream 2: AC-3 Audio (0x81) on PID 0x0034
    pmt[22] = 0x81;
    pmt[23] = 0xE0;
    pmt[24] = 0x34;
    pmt[25] = 0xF0;
    pmt[26] = 0x00;

    let mut pes_pkt = [0xFFu8; 188];
    pes_pkt[0] = 0x47;
    pes_pkt[1] = 0x40;
    pes_pkt[2] = 0x31; // Video PID 0x0031 + PUSI
    pes_pkt[3] = 0x10;
    pes_pkt[4] = 0x00;
    pes_pkt[5] = 0x00;
    pes_pkt[6] = 0x01;
    pes_pkt[7] = 0xE0; // PES video stream
    pes_pkt[8] = 0x00;
    pes_pkt[9] = 0x00;
    pes_pkt[10] = 0x80;
    pes_pkt[11] = 0x00;
    pes_pkt[12] = 0x00; // header_data_length = 0
    let copy_n = es_payload.len().min(188 - 13);
    pes_pkt[13..13 + copy_n].copy_from_slice(&es_payload[..copy_n]);

    vec![pat, pmt, pes_pkt]
}
