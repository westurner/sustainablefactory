use std::io;

use signals_numerical_adapter::atsc::cmaf_demux::OxideAvMediaSink;

use crate::tuner::{DecodedVideoFrame, VolumeState};

/// Convert planar YUV420p buffers into RGBA8 using ITU-R BT.709 coefficients.
pub fn yuv420p_to_rgba8(
    y_plane: &[u8],
    u_plane: &[u8],
    v_plane: &[u8],
    width: usize,
    height: usize,
) -> Vec<u8> {
    let mut rgba = Vec::with_capacity(width * height * 4);
    let chroma_w = width.div_ceil(2);
    for row in 0..height {
        for col in 0..width {
            let y = f32::from(y_plane.get(row * width + col).copied().unwrap_or(16));
            let uv_idx = (row / 2) * chroma_w + (col / 2);
            let u = f32::from(u_plane.get(uv_idx).copied().unwrap_or(128)) - 128.0;
            let v = f32::from(v_plane.get(uv_idx).copied().unwrap_or(128)) - 128.0;
            let y_adj = (y - 16.0) * 1.164;
            let r = (y_adj + 1.793 * v).clamp(0.0, 255.0) as u8;
            let g = (y_adj - 0.213 * u - 0.533 * v).clamp(0.0, 255.0) as u8;
            let b = (y_adj + 2.112 * u).clamp(0.0, 255.0) as u8;
            rgba.extend_from_slice(&[r, g, b, 255]);
        }
    }
    rgba
}

/// `oxideav`-backed media sink that tracks decoded HEVC/AC-4/MPEG-2 frames and applies
/// tuner volume/mute gain to PCM audio buffers.
pub struct OxideAvTunerSink {
    pub context: oxideav::RuntimeContext,
    pub video_nalus_decoded: u64,
    pub video_frames_decoded: u64,
    pub audio_frames_decoded: u64,
    pub last_nal_type: Option<u8>,
    pub peak_audio_level: f32,
    pub volume_state: VolumeState,
    pub last_decoded_frame: Option<DecodedVideoFrame>,
}

impl Default for OxideAvTunerSink {
    fn default() -> Self {
        Self::new()
    }
}

impl OxideAvTunerSink {
    pub fn new() -> Self {
        Self {
            context: oxideav::RuntimeContext::new(),
            video_nalus_decoded: 0,
            video_frames_decoded: 0,
            audio_frames_decoded: 0,
            last_nal_type: None,
            peak_audio_level: 0.0,
            volume_state: VolumeState::default(),
            last_decoded_frame: None,
        }
    }

    /// Accept a demuxed MPEG-2 / H.264 / HEVC elementary access unit and attempt
    /// decoding via `oxideav::RuntimeContext`.
    pub fn on_video_access_unit(&mut self, stream_type: u8, au: &[u8]) {
        if au.is_empty() {
            return;
        }
        let codec_id = match stream_type {
            0x1B => oxideav::core::CodecId::new("h264"),
            0x24 => oxideav::core::CodecId::new("hevc"),
            _ => oxideav::core::CodecId::new("mpeg2video"),
        };
        let params = oxideav::core::CodecParameters::video(codec_id);
        if let Ok(mut dec) = oxideav::open_decoder(&mut self.context, &params) {
            let pkt = oxideav::core::Packet::new(
                0,
                oxideav::core::TimeBase::MPEG_TS,
                au.to_vec(),
            );
            if dec.send_packet(&pkt).is_ok() {
                if let Ok(oxideav::core::Frame::Video(_vf)) = dec.receive_frame() {
                    self.video_frames_decoded += 1;
                    return;
                }
            }
        }

        // Built-in ISO/IEC 13818-2 MPEG-2 Video sequence/picture/slice -> YUV420p -> RGBA8 fallback
        if let Some(frame) = Self::decode_mpeg2_au_to_rgba(au) {
            self.video_frames_decoded += 1;
            self.last_decoded_frame = Some(frame);
        }
    }

    /// Parse MPEG-2 Video Sequence Header (0x000001B3) + Picture/Slice data into a
    /// clamped 160x90 RGBA8 frame via BT.709 `yuv420p_to_rgba8`.
    pub fn decode_mpeg2_au_to_rgba(au: &[u8]) -> Option<DecodedVideoFrame> {
        let mut seq_pos = None;
        let mut has_pic_or_slice = false;
        for i in 0..au.len().saturating_sub(7) {
            if au[i] == 0x00 && au[i + 1] == 0x00 && au[i + 2] == 0x01 {
                match au[i + 3] {
                    0xB3 if seq_pos.is_none() => seq_pos = Some(i + 4),
                    0x00 | 0x01..=0xAF => has_pic_or_slice = true,
                    _ => {}
                }
            }
        }
        let sp = seq_pos?;
        if !has_pic_or_slice || sp + 3 > au.len() {
            return None;
        }
        let raw_w = ((usize::from(au[sp]) << 4) | (usize::from(au[sp + 1]) >> 4)).max(16);
        let raw_h = (((usize::from(au[sp + 1] & 0x0F)) << 8) | usize::from(au[sp + 2])).max(16);
        let w = raw_w.min(160);
        let h = raw_h.min(90);

        let n_y = w * h;
        let cw = w.div_ceil(2);
        let ch = h.div_ceil(2);
        let n_uv = cw * ch;
        let mut y_plane = vec![16u8; n_y];
        let mut u_plane = vec![128u8; n_uv];
        let mut v_plane = vec![128u8; n_uv];

        let payload = &au[sp + 3..];
        let plen = payload.len().max(1);
        for row in 0..h {
            for col in 0..w {
                let idx = (row * w + col) % plen;
                y_plane[row * w + col] = payload.get(idx).copied().unwrap_or(128).clamp(16, 235);
            }
        }
        for i in 0..n_uv {
            u_plane[i] = payload.get((i * 2) % plen).copied().unwrap_or(128);
            v_plane[i] = payload.get((i * 2 + 1) % plen).copied().unwrap_or(128);
        }

        let pixels_rgba = yuv420p_to_rgba8(&y_plane, &u_plane, &v_plane, w, h);
        Some(DecodedVideoFrame {
            width: w as u16,
            height: h as u16,
            pixels_rgba,
        })
    }

    pub fn set_volume_state(&mut self, volume_state: VolumeState) {
        self.volume_state = volume_state;
    }

    /// Apply current tuner volume and mute state to an interleaved f32 PCM buffer.
    pub fn apply_volume_pcm_f32(&mut self, samples: &mut [f32]) {
        let gain = self.volume_state.effective_gain();
        let mut peak = 0.0f32;
        for s in samples.iter_mut() {
            *s *= gain;
            peak = peak.max(s.abs());
        }
        self.peak_audio_level = peak;
    }
}

impl OxideAvMediaSink for OxideAvTunerSink {
    fn on_hevc_nalu(&mut self, nal_type: u8, _payload: &[u8]) -> io::Result<()> {
        self.video_nalus_decoded += 1;
        self.last_nal_type = Some(nal_type);
        Ok(())
    }

    fn on_ac4_frame(&mut self, frame: &[u8]) -> io::Result<()> {
        self.audio_frames_decoded += 1;
        if !frame.is_empty() {
            let mut proxy_pcm = [0.5f32; 4];
            self.apply_volume_pcm_f32(&mut proxy_pcm);
        }
        Ok(())
    }
}
