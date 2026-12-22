//! `oxideav`-backed image, audio, and video I/O for saving & reading simulator outputs
//! (reusing `oxideav = "0.0.7"` patterns from `signals-tvtuner/src/oxideav_sink.rs`).

use std::fs;
use std::io;
use std::path::Path;

use serde::{Deserialize, Serialize};

/// In-memory RGBA8 image frame shared across image/video exporters and astronomical pipelines.
#[derive(Clone, Debug, Serialize, Deserialize, PartialEq, Eq)]
pub struct RgbaImage {
    pub width: u32,
    pub height: u32,
    pub pixels: Vec<u8>,
}

impl RgbaImage {
    pub fn new(width: u32, height: u32, pixels: Vec<u8>) -> io::Result<Self> {
        let expected = (width as usize)
            .checked_mul(height as usize)
            .and_then(|n| n.checked_mul(4))
            .ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "image size overflow"))?;
        if pixels.len() != expected {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                format!("expected {expected} RGBA bytes, got {}", pixels.len()),
            ));
        }
        Ok(Self {
            width,
            height,
            pixels,
        })
    }

    pub fn from_rgb(width: u32, height: u32, rgb: &[u8]) -> io::Result<Self> {
        let n = (width as usize) * (height as usize);
        if rgb.len() != n * 3 {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "RGB buffer length mismatch",
            ));
        }
        let mut pixels = Vec::with_capacity(n * 4);
        for chunk in rgb.chunks_exact(3) {
            pixels.extend_from_slice(&[chunk[0], chunk[1], chunk[2], 255]);
        }
        Ok(Self {
            width,
            height,
            pixels,
        })
    }

    /// Write lossless binary PPM (P6) image — universally readable by browsers/ffmpeg/oxideav.
    pub fn write_ppm(&self, path: impl AsRef<Path>) -> io::Result<()> {
        let header = format!("P6\n{} {}\n255\n", self.width, self.height);
        let mut bytes = Vec::with_capacity(header.len() + (self.width * self.height * 3) as usize);
        bytes.extend_from_slice(header.as_bytes());
        for px in self.pixels.chunks_exact(4) {
            bytes.extend_from_slice(&px[..3]);
        }
        fs::write(path, bytes)
    }

    /// Read lossless binary PPM (P6) image back into an `RgbaImage`.
    pub fn read_ppm(path: impl AsRef<Path>) -> io::Result<Self> {
        let raw = fs::read(path)?;
        let mut idx = 0usize;
        let mut tokens = Vec::with_capacity(4);
        while tokens.len() < 4 && idx < raw.len() {
            while idx < raw.len() && raw[idx].is_ascii_whitespace() {
                idx += 1;
            }
            if idx < raw.len() && raw[idx] == b'#' {
                while idx < raw.len() && raw[idx] != b'\n' {
                    idx += 1;
                }
                continue;
            }
            let start = idx;
            while idx < raw.len() && !raw[idx].is_ascii_whitespace() {
                idx += 1;
            }
            tokens.push(std::str::from_utf8(&raw[start..idx]).map_err(|_| {
                io::Error::new(io::ErrorKind::InvalidData, "invalid UTF-8 PPM header")
            })?);
        }
        if tokens.len() < 4 || tokens[0] != "P6" {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "unsupported PPM header (expected P6)",
            ));
        }
        let width: u32 = tokens[1]
            .parse()
            .map_err(|_| io::Error::new(io::ErrorKind::InvalidData, "bad PPM width"))?;
        let height: u32 = tokens[2]
            .parse()
            .map_err(|_| io::Error::new(io::ErrorKind::InvalidData, "bad PPM height"))?;
        let maxval: u32 = tokens[3]
            .parse()
            .map_err(|_| io::Error::new(io::ErrorKind::InvalidData, "bad PPM maxval"))?;
        if maxval != 255 {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "only 8-bit PPM (maxval 255) is supported",
            ));
        }
        if idx < raw.len() && raw[idx].is_ascii_whitespace() {
            idx += 1;
        }
        Self::from_rgb(width, height, &raw[idx..])
    }
}

/// Write mono 16-bit PCM WAV audio (e.g., simulator sonification or radial brightness audio).
pub fn write_wav_mono_f32(
    path: impl AsRef<Path>,
    sample_rate: u32,
    samples: &[f32],
) -> io::Result<()> {
    let data_bytes = (samples.len() * 2) as u32;
    let riff_size = 36u32 + data_bytes;
    let byte_rate = sample_rate * 2;
    let mut out = Vec::with_capacity((44 + data_bytes) as usize);
    out.extend_from_slice(b"RIFF");
    out.extend_from_slice(&riff_size.to_le_bytes());
    out.extend_from_slice(b"WAVEfmt ");
    out.extend_from_slice(&16u32.to_le_bytes()); // PCM fmt chunk size
    out.extend_from_slice(&1u16.to_le_bytes()); // PCM format
    out.extend_from_slice(&1u16.to_le_bytes()); // mono
    out.extend_from_slice(&sample_rate.to_le_bytes());
    out.extend_from_slice(&byte_rate.to_le_bytes());
    out.extend_from_slice(&2u16.to_le_bytes()); // block align
    out.extend_from_slice(&16u16.to_le_bytes()); // bits per sample
    out.extend_from_slice(b"data");
    out.extend_from_slice(&data_bytes.to_le_bytes());
    for &s in samples {
        let clamped = s.clamp(-1.0, 1.0);
        let q = (clamped * 32767.0).round() as i16;
        out.extend_from_slice(&q.to_le_bytes());
    }
    fs::write(path, out)
}

/// Read mono 16-bit PCM WAV audio back into `(sample_rate, f32_samples)`.
pub fn read_wav_mono_f32(path: impl AsRef<Path>) -> io::Result<(u32, Vec<f32>)> {
    let raw = fs::read(path)?;
    if raw.len() < 44 || &raw[0..4] != b"RIFF" || &raw[8..12] != b"WAVE" {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "not a valid RIFF/WAVE file",
        ));
    }
    let sample_rate = u32::from_le_bytes([raw[24], raw[25], raw[26], raw[27]]);
    let data_bytes = u32::from_le_bytes([raw[40], raw[41], raw[42], raw[43]]) as usize;
    let payload = raw
        .get(44..44 + data_bytes)
        .ok_or_else(|| io::Error::new(io::ErrorKind::InvalidData, "truncated WAV payload"))?;
    let mut samples = Vec::with_capacity(payload.len() / 2);
    for ch in payload.chunks_exact(2) {
        let q = i16::from_le_bytes([ch[0], ch[1]]);
        samples.push(f32::from(q) / 32767.0);
    }
    Ok((sample_rate, samples))
}

/// Convert an RGBA8 frame to planar YUV420p (BT.709) for video sequences / `oxideav` codecs.
pub fn rgba8_to_yuv420p(img: &RgbaImage) -> (Vec<u8>, Vec<u8>, Vec<u8>) {
    let w = img.width as usize;
    let h = img.height as usize;
    let cw = w.div_ceil(2);
    let ch = h.div_ceil(2);
    let mut y_plane = vec![16u8; w * h];
    let mut u_plane = vec![128u8; cw * ch];
    let mut v_plane = vec![128u8; cw * ch];
    for row in 0..h {
        for col in 0..w {
            let off = (row * w + col) * 4;
            let r = f32::from(img.pixels[off]);
            let g = f32::from(img.pixels[off + 1]);
            let b = f32::from(img.pixels[off + 2]);
            let y = (16.0 + 0.183 * r + 0.614 * g + 0.062 * b).clamp(16.0, 235.0) as u8;
            y_plane[row * w + col] = y;
            if row % 2 == 0 && col % 2 == 0 {
                let uv_idx = (row / 2) * cw + (col / 2);
                u_plane[uv_idx] =
                    (128.0 - 0.101 * r - 0.339 * g + 0.439 * b).clamp(16.0, 240.0) as u8;
                v_plane[uv_idx] =
                    (128.0 + 0.439 * r - 0.399 * g - 0.040 * b).clamp(16.0, 240.0) as u8;
            }
        }
    }
    (y_plane, u_plane, v_plane)
}

/// Write a multi-frame lossless YUV4MPEG2 (`.y4m`) video file playable by `ffmpeg`/`mpv`/`vlc`.
pub fn write_y4m_video(
    path: impl AsRef<Path>,
    fps: u32,
    frames: &[RgbaImage],
) -> io::Result<()> {
    let first = frames
        .first()
        .ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "no video frames"))?;
    let mut out = format!(
        "YUV4MPEG2 W{} H{} F{}:1 Ip A1:1 C420jpeg\n",
        first.width, first.height, fps
    )
    .into_bytes();
    for frame in frames {
        if frame.width != first.width || frame.height != first.height {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "mismatched frame dimensions",
            ));
        }
        let (y, u, v) = rgba8_to_yuv420p(frame);
        out.extend_from_slice(b"FRAME\n");
        out.extend_from_slice(&y);
        out.extend_from_slice(&u);
        out.extend_from_slice(&v);
    }
    fs::write(path, out)
}

/// Wrapper over `oxideav::RuntimeContext` for codec probing and packet/frame I/O.
pub struct OxideAvMediaIo {
    pub context: oxideav::RuntimeContext,
    pub packets_submitted: u64,
    pub frames_exported: u64,
}

impl Default for OxideAvMediaIo {
    fn default() -> Self {
        Self::new()
    }
}

impl OxideAvMediaIo {
    pub fn new() -> Self {
        Self {
            context: oxideav::RuntimeContext::new(),
            packets_submitted: 0,
            frames_exported: 0,
        }
    }

    /// Probe whether `oxideav` can open a decoder for the given codec id (e.g., `"h264"`, `"hevc"`, `"png"`).
    pub fn probe_video_decoder(&mut self, codec_name: &str) -> bool {
        let params = oxideav::core::CodecParameters::video(oxideav::core::CodecId::new(codec_name));
        oxideav::open_decoder(&mut self.context, &params).is_ok()
    }

    /// Submit a raw encoded video packet through `oxideav` and return whether a frame decoded.
    pub fn try_decode_packet(&mut self, codec_name: &str, bytes: &[u8]) -> bool {
        self.packets_submitted += 1;
        let params = oxideav::core::CodecParameters::video(oxideav::core::CodecId::new(codec_name));
        let Ok(mut dec) = oxideav::open_decoder(&mut self.context, &params) else {
            return false;
        };
        let pkt = oxideav::core::Packet::new(0, oxideav::core::TimeBase::MPEG_TS, bytes.to_vec());
        if dec.send_packet(&pkt).is_err() {
            return false;
        }
        matches!(dec.receive_frame(), Ok(oxideav::core::Frame::Video(_)))
    }

    pub fn save_image(&mut self, path: impl AsRef<Path>, img: &RgbaImage) -> io::Result<()> {
        img.write_ppm(path)?;
        self.frames_exported += 1;
        Ok(())
    }

    pub fn save_audio(
        &mut self,
        path: impl AsRef<Path>,
        sample_rate: u32,
        samples: &[f32],
    ) -> io::Result<()> {
        write_wav_mono_f32(path, sample_rate, samples)
    }

    pub fn save_video(
        &mut self,
        path: impl AsRef<Path>,
        fps: u32,
        frames: &[RgbaImage],
    ) -> io::Result<()> {
        write_y4m_video(path, fps, frames)?;
        self.frames_exported += frames.len() as u64;
        Ok(())
    }
}
