use std::fs::File;
use std::io::{self, BufReader, Read};
use std::path::Path;

#[cfg(feature = "soapy")]
use num_complex::Complex;

/// Hardware-agnostic IQ sample source (SoapySDR, offline `.cu8`/`.cs16`/`.cf32` file, or synthetic).
pub trait IqSource {
    /// Fill `out` with up to `out.len()` normalized `[I, Q]` samples. Returns `Ok(0)` on EOF.
    fn read_block(&mut self, out: &mut [[f32; 2]]) -> io::Result<usize>;
    /// Configured sample rate in Hz.
    fn sample_rate_hz(&self) -> f64;
}

/// Parsed SoapySDR device specification (e.g., `"driver=airspy"`, `"driver=hackrf"`,
/// `"driver=plutosdr,uri=ip:192.168.2.1"`, `"driver=rtlsdr,serial=00000001"`).
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct SoapyDriverSpec {
    pub raw_args: String,
    pub driver: String,
    pub is_wideband_capable: bool,
    pub recommended_fs_hz: u32,
}

impl SoapyDriverSpec {
    pub fn parse(args: &str) -> Self {
        let mut driver = "rtlsdr".to_string();
        for part in args.split(',') {
            let trimmed = part.trim();
            if let Some(val) = trimmed.strip_prefix("driver=") {
                driver = val.trim().to_ascii_lowercase();
            }
        }
        let (is_wideband_capable, recommended_fs_hz) = match driver.as_str() {
            "airspy" => (true, 10_000_000),
            "hackrf" => (true, 8_000_000),
            "lime" | "limesdr" => (true, 8_000_000),
            "bladerf" => (true, 8_000_000),
            "plutosdr" => (true, 6_144_000),
            "uhd" | "usrp" => (true, 8_000_000),
            "sdrplay" => (true, 8_000_000),
            _ => (false, 3_200_000),
        };
        Self {
            raw_args: args.to_string(),
            driver,
            is_wideband_capable,
            recommended_fs_hz,
        }
    }
}

#[cfg(feature = "soapy")]
pub struct SoapySdrSource {
    _dev: soapysdr::Device,
    stream: soapysdr::RxStream<Complex<f32>>,
    sample_buf: Vec<Complex<f32>>,
    fs_hz: f64,
}

#[cfg(feature = "soapy")]
fn read_soapy_samples(
    out: &mut [[f32; 2]],
    sample_buf: &mut Vec<Complex<f32>>,
    mut read: impl FnMut(&mut [Complex<f32>]) -> io::Result<usize>,
) -> io::Result<usize> {
    if out.is_empty() {
        return Ok(0);
    }
    sample_buf.resize(out.len(), Complex::new(0.0, 0.0));
    let n = read(&mut sample_buf[..out.len()])?;
    for (dst, sample) in out[..n].iter_mut().zip(&sample_buf[..n]) {
        *dst = [sample.re, sample.im];
    }
    Ok(n)
}

#[cfg(feature = "soapy")]
impl SoapySdrSource {
    pub fn open(
        args: &str,
        channel: usize,
        freq_hz: f64,
        fs_hz: f64,
        bw_hz: f64,
        gain_db: Option<f64>,
    ) -> io::Result<Self> {
        let map_err = |e: soapysdr::Error| io::Error::other(e.to_string());
        let dev = soapysdr::Device::new(args).map_err(map_err)?;

        dev.set_sample_rate(soapysdr::Direction::Rx, channel, fs_hz)
            .map_err(map_err)?;
        dev.set_frequency(soapysdr::Direction::Rx, channel, freq_hz, ())
            .map_err(map_err)?;
        let _ = dev.set_bandwidth(soapysdr::Direction::Rx, channel, bw_hz);

        if let Some(g) = gain_db {
            let _ = dev.set_gain_mode(soapysdr::Direction::Rx, channel, false);
            dev.set_gain(soapysdr::Direction::Rx, channel, g)
                .map_err(map_err)?;
        } else {
            let _ = dev.set_gain_mode(soapysdr::Direction::Rx, channel, true);
        }

        let mut stream = dev.rx_stream::<Complex<f32>>(&[channel]).map_err(map_err)?;
        stream.activate(None).map_err(map_err)?;

        Ok(Self {
            _dev: dev,
            stream,
            sample_buf: Vec::new(),
            fs_hz,
        })
    }
}

#[cfg(feature = "soapy")]
impl IqSource for SoapySdrSource {
    fn read_block(&mut self, out: &mut [[f32; 2]]) -> io::Result<usize> {
        read_soapy_samples(out, &mut self.sample_buf, |buf| {
            self.stream
                .read(&mut [buf], 1_000_000)
                .map_err(|e| io::Error::other(e.to_string()))
        })
    }

    fn sample_rate_hz(&self) -> f64 {
        self.fs_hz
    }
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Default)]
pub enum IqFileFormat {
    #[default]
    Cu8, // rtl_sdr unsigned 8-bit IQ
    Cs16, // HackRF / BladeRF / USRP signed 16-bit LE IQ
    Cf32, // GNU Radio 32-bit float LE IQ
}

pub struct FileIqSource {
    reader: BufReader<File>,
    fmt: IqFileFormat,
    fs_hz: f64,
    raw_buf: Vec<u8>,
}

impl FileIqSource {
    pub fn open(
        path: &Path,
        fmt: IqFileFormat,
        fs_hz: f64,
        block_samples: usize,
    ) -> io::Result<Self> {
        let bps = match fmt {
            IqFileFormat::Cu8 => 2,
            IqFileFormat::Cs16 => 4,
            IqFileFormat::Cf32 => 8,
        };
        Ok(Self {
            reader: BufReader::new(File::open(path)?),
            fmt,
            fs_hz,
            raw_buf: vec![0u8; block_samples * bps],
        })
    }
}

impl IqSource for FileIqSource {
    fn read_block(&mut self, out: &mut [[f32; 2]]) -> io::Result<usize> {
        let bps = match self.fmt {
            IqFileFormat::Cu8 => 2,
            IqFileFormat::Cs16 => 4,
            IqFileFormat::Cf32 => 8,
        };
        let target = out.len() * bps;
        if self.raw_buf.len() < target {
            self.raw_buf.resize(target, 0);
        }
        let mut filled = 0;
        while filled < target {
            let n = self.reader.read(&mut self.raw_buf[filled..target])?;
            if n == 0 {
                break;
            }
            filled += n;
        }
        let samples = filled / bps;
        if samples == 0 {
            return Ok(0);
        }

        match self.fmt {
            IqFileFormat::Cu8 => {
                for (dst, c) in out[..samples]
                    .iter_mut()
                    .zip(self.raw_buf[..samples * 2].chunks_exact(2))
                {
                    *dst = [
                        (f32::from(c[0]) - 127.5) / 127.5,
                        (f32::from(c[1]) - 127.5) / 127.5,
                    ];
                }
            }
            IqFileFormat::Cs16 => {
                for (dst, c) in out[..samples]
                    .iter_mut()
                    .zip(self.raw_buf[..samples * 4].chunks_exact(4))
                {
                    let i = f32::from(i16::from_le_bytes([c[0], c[1]])) / 32768.0;
                    let q = f32::from(i16::from_le_bytes([c[2], c[3]])) / 32768.0;
                    *dst = [i, q];
                }
            }
            IqFileFormat::Cf32 => {
                for (dst, c) in out[..samples]
                    .iter_mut()
                    .zip(self.raw_buf[..samples * 8].chunks_exact(8))
                {
                    let i = f32::from_le_bytes(c[0..4].try_into().unwrap());
                    let q = f32::from_le_bytes(c[4..8].try_into().unwrap());
                    *dst = [i, q];
                }
            }
        }
        Ok(samples)
    }

    fn sample_rate_hz(&self) -> f64 {
        self.fs_hz
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;
    use tempfile::NamedTempFile;

    #[cfg(feature = "soapy")]
    #[test]
    fn test_soapy_sample_buffer_preserves_iq_and_unread_output() {
        use soapysdr::StreamSample;

        assert_eq!(Complex::<f32>::STREAM_FORMAT, soapysdr::Format::CF32);

        let mut sample_buf = Vec::new();
        let mut out = [[9.0, 8.0]; 3];
        let n = read_soapy_samples(&mut out, &mut sample_buf, |buf| {
            assert_eq!(buf.len(), 3);
            buf[0] = Complex::new(0.25, -0.75);
            buf[1] = Complex::new(-0.5, 0.125);
            buf[2] = Complex::new(1.0, 2.0);
            Ok(2)
        })
        .unwrap();
        assert_eq!(n, 2);
        assert_eq!(out, [[0.25, -0.75], [-0.5, 0.125], [9.0, 8.0]]);
        assert_eq!(sample_buf.len(), 3);

        let n = read_soapy_samples(&mut out[..1], &mut sample_buf, |buf| {
            assert_eq!(buf.len(), 1);
            buf[0] = Complex::new(-1.0, 0.5);
            Ok(1)
        })
        .unwrap();
        assert_eq!(n, 1);
        assert_eq!(out, [[-1.0, 0.5], [-0.5, 0.125], [9.0, 8.0]]);

        let n = read_soapy_samples(&mut [], &mut sample_buf, |_| {
            panic!("empty output should not read from the stream")
        })
        .unwrap();
        assert_eq!(n, 0);

        let n = read_soapy_samples(&mut out, &mut sample_buf, |_| Ok(0)).unwrap();
        assert_eq!(n, 0);
        assert_eq!(out, [[-1.0, 0.5], [-0.5, 0.125], [9.0, 8.0]]);

        let err = read_soapy_samples(&mut out, &mut sample_buf, |_| {
            Err(io::Error::new(io::ErrorKind::TimedOut, "stream timeout"))
        })
        .unwrap_err();
        assert_eq!(err.kind(), io::ErrorKind::TimedOut);
        assert_eq!(out, [[-1.0, 0.5], [-0.5, 0.125], [9.0, 8.0]]);
    }

    #[test]
    fn test_soapy_driver_spec_parsing() {
        let airspy = SoapyDriverSpec::parse("driver=airspy");
        assert_eq!(airspy.driver, "airspy");
        assert!(airspy.is_wideband_capable);
        assert_eq!(airspy.recommended_fs_hz, 10_000_000);

        let rtl = SoapyDriverSpec::parse("driver=rtlsdr,serial=00000001");
        assert_eq!(rtl.driver, "rtlsdr");
        assert!(!rtl.is_wideband_capable);
        assert_eq!(rtl.recommended_fs_hz, 3_200_000);
    }

    #[test]
    fn test_file_iq_source_cs16_and_cf32() {
        let mut f_cs16 = NamedTempFile::new().unwrap();
        f_cs16.write_all(&16384i16.to_le_bytes()).unwrap();
        f_cs16.write_all(&(-16384i16).to_le_bytes()).unwrap();
        f_cs16.flush().unwrap();

        let mut src =
            FileIqSource::open(f_cs16.path(), IqFileFormat::Cs16, 8_000_000.0, 4).unwrap();
        let mut out = [[0.0f32; 2]; 2];
        let n = src.read_block(&mut out).unwrap();
        assert_eq!(n, 1);
        assert!((out[0][0] - 0.5).abs() < 1e-4);
        assert!((out[0][1] + 0.5).abs() < 1e-4);

        let mut f_cf32 = NamedTempFile::new().unwrap();
        f_cf32.write_all(&0.25f32.to_le_bytes()).unwrap();
        f_cf32.write_all(&(-0.75f32).to_le_bytes()).unwrap();
        f_cf32.flush().unwrap();

        let mut src2 =
            FileIqSource::open(f_cf32.path(), IqFileFormat::Cf32, 6_144_000.0, 4).unwrap();
        let n2 = src2.read_block(&mut out).unwrap();
        assert_eq!(n2, 1);
        assert!((out[0][0] - 0.25).abs() < 1e-6);
        assert!((out[0][1] + 0.75).abs() < 1e-6);
    }
}
