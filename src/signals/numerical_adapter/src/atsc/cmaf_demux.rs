use std::io::{self, Error, ErrorKind};

/// Codec sink trait implemented by `oxideav-hevc` and `oxideav-ac4` decoders.
pub trait OxideAvMediaSink {
    fn on_hevc_nalu(&mut self, nal_type: u8, payload: &[u8]) -> io::Result<()>;
    fn on_ac4_frame(&mut self, frame: &[u8]) -> io::Result<()>;
}

#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum CmafTrackKind {
    HevcVideo,
    Ac4Audio,
}

/// Zero-copy ISOBMFF / CMAF box iterator (parses 8-byte standard and 16-byte largesize boxes).
pub fn iter_boxes(mut data: &[u8]) -> impl Iterator<Item = ([u8; 4], &[u8])> {
    std::iter::from_fn(move || {
        if data.len() < 8 {
            return None;
        }
        let size32 = u32::from_be_bytes(data[0..4].try_into().ok()?) as usize;
        let fourcc: [u8; 4] = data[4..8].try_into().ok()?;
        let (box_size, hdr_len) = if size32 == 1 {
            if data.len() < 16 {
                return None;
            }
            let size64 = u64::from_be_bytes(data[8..16].try_into().ok()?) as usize;
            (size64, 16)
        } else if size32 == 0 {
            (data.len(), 8)
        } else {
            (size32, 8)
        };

        if box_size < hdr_len || box_size > data.len() {
            return None;
        }
        let payload = &data[hdr_len..box_size];
        data = &data[box_size..];
        Some((fourcc, payload))
    })
}

/// Demux a reassembled ROUTE/LCT CMAF segment (`moof` + `mdat`) into `oxideav` codecs.
pub fn demux_cmaf_to_oxideav<S: OxideAvMediaSink>(
    segment: &[u8],
    track_kind: CmafTrackKind,
    sink: &mut S,
) -> io::Result<usize> {
    let mut frames_dispatched = 0usize;

    for (fourcc, payload) in iter_boxes(segment) {
        if &fourcc != b"mdat" {
            continue;
        }

        match track_kind {
            CmafTrackKind::HevcVideo => {
                // CMAF HEVC stores 4-byte big-endian length-prefixed NAL units inside `mdat`
                let mut pos = 0usize;
                while pos + 4 <= payload.len() {
                    let nal_len = u32::from_be_bytes(payload[pos..pos + 4].try_into().unwrap()) as usize;
                    pos += 4;
                    if nal_len == 0 || pos + nal_len > payload.len() {
                        return Err(Error::new(ErrorKind::InvalidData, "Truncated HEVC NALU in mdat"));
                    }
                    let nalu = &payload[pos..pos + nal_len];
                    // HEVC NAL unit type is bits [6:1] of the first header byte
                    let nal_type = (nalu[0] >> 1) & 0x3F;
                    sink.on_hevc_nalu(nal_type, nalu)?;
                    pos += nal_len;
                    frames_dispatched += 1;
                }
            }
            CmafTrackKind::Ac4Audio => {
                // AC-4 sync frames start with 0xAC40 (no CRC) or 0xAC41 (CRC) followed by frame size
                let mut pos = 0usize;
                while pos + 4 <= payload.len() {
                    let sync = u16::from_be_bytes([payload[pos], payload[pos + 1]]);
                    if sync != 0xAC40 && sync != 0xAC41 {
                        // Raw TOC frame without sync wrapper (common in CMAF): pass whole mdat
                        sink.on_ac4_frame(&payload[pos..])?;
                        frames_dispatched += 1;
                        break;
                    }
                    let mut size = u16::from_be_bytes([payload[pos + 2], payload[pos + 3]]) as usize;
                    let mut hdr = 4usize;
                    if size == 0xFFFF && pos + 7 <= payload.len() {
                        size = ((payload[pos + 4] as usize) << 16)
                            | ((payload[pos + 5] as usize) << 8)
                            | (payload[pos + 6] as usize);
                        hdr = 7;
                    }
                    let crc_len = if sync == 0xAC41 { 2 } else { 0 };
                    let total = hdr + size + crc_len;
                    if pos + total > payload.len() {
                        return Err(Error::new(ErrorKind::InvalidData, "Truncated AC-4 frame in mdat"));
                    }
                    sink.on_ac4_frame(&payload[pos..pos + total])?;
                    pos += total;
                    frames_dispatched += 1;
                }
            }
        }
    }

    Ok(frames_dispatched)
}
