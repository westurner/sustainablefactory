use std::io::Read;
use std::time::Duration;

use nusb::transfer::{Bulk, ControlIn, ControlOut, ControlType, In, Recipient};
use nusb::{Interface, MaybeFuture};

const CTRL_TIMEOUT: Duration = Duration::from_millis(500);
const XTAL_FREQ_HZ: u64 = 28_800_000;
const R820T_IF_FREQ_HZ: u64 = 3_570_000;
const R820T_I2C_ADDR: u16 = 0x34;
const R828D_I2C_ADDR: u16 = 0x74;

// RTL2832U USB register blocks
const USBB: u16 = 1;
const SYSB: u16 = 2;
const IICB: u16 = 6;

const USB_SYSCTL: u16 = 0x2000;
const USB_EPA_CTL: u16 = 0x2148;
const USB_EPA_MAXPKT: u16 = 0x2158;

const DEMOD_CTL: u16 = 0x3000;
const DEMOD_CTL_1: u16 = 0x300B;

const KNOWN_RTLSDR_VID_PID: &[(u16, u16, &str)] = &[
    (0x0BDA, 0x2832, "Generic RTL2832U"),
    (0x0BDA, 0x2838, "RTL2832U / NESDR SMart"),
    (0x0CCD, 0x00A9, "Terratec Cinergy T Stick Black"),
    (0x0CCD, 0x00B3, "Terratec NOXON DAB/DAB+"),
    (0x0CCD, 0x00D3, "Terratec Cinergy T Stick RC"),
    (0x1F4D, 0xB803, "GTek T803"),
    (0x1F4D, 0xC803, "Lifeview LV5TDeluxe"),
    (0x1B80, 0xD3A4, "Twintech UT-40"),
    (0x1D19, 0x1101, "Dexatek DK DVB-T Dongle"),
    (0x1D19, 0x1104, "Dexatek DK mini DVB-T Dongle"),
];

#[derive(Clone, Debug)]
pub struct NativeUsbDeviceInfo {
    pub index: usize,
    pub vendor_id: u16,
    pub product_id: u16,
    pub label: String,
}

pub fn probe_native_usb_rtlsdr() -> Result<Vec<NativeUsbDeviceInfo>, String> {
    let iter = nusb::list_devices()
        .wait()
        .map_err(|e| format!("USB enumeration failed: {e}"))?;
    let mut found = Vec::new();
    for dev in iter {
        let vid = dev.vendor_id();
        let pid = dev.product_id();
        if let Some((_, _, base_name)) = KNOWN_RTLSDR_VID_PID
            .iter()
            .find(|&&(v, p, _)| v == vid && p == pid)
        {
            let prod = dev
                .product_string()
                .map(|s| s.to_string())
                .unwrap_or_else(|| (*base_name).to_string());
            found.push(NativeUsbDeviceInfo {
                index: found.len(),
                vendor_id: vid,
                product_id: pid,
                label: format!("{prod} ({vid:04x}:{pid:04x})"),
            });
        }
    }
    Ok(found)
}

pub struct Rtl2832uNativeDevice {
    iface: Interface,
    pub label: String,
    pub vendor_id: u16,
    pub product_id: u16,
    tuner_i2c_addr: u16,
    r820t_regs: [u8; 32],
}

impl Rtl2832uNativeDevice {
    pub fn open(
        device_index: usize,
        center_freq_hz: u64,
        sample_rate_hz: u32,
        rf_gain_db: f32,
    ) -> Result<Self, String> {
        let iter = nusb::list_devices()
            .wait()
            .map_err(|e| format!("USB list_devices failed: {e}"))?;
        let matches: Vec<_> = iter
            .filter(|dev| {
                KNOWN_RTLSDR_VID_PID
                    .iter()
                    .any(|&(v, p, _)| v == dev.vendor_id() && p == dev.product_id())
            })
            .collect();

        let dev_info = matches.into_iter().nth(device_index).ok_or_else(|| {
            "No RTL-SDR USB device found via pure-Rust USB (0bda:2838). If running inside a container, pass --device=/dev/bus/usb or run signals-tvtuner on the host OS.".to_string()
        })?;

        let vid = dev_info.vendor_id();
        let pid = dev_info.product_id();
        let label = dev_info
            .product_string()
            .map(|s| s.to_string())
            .unwrap_or_else(|| format!("RTL2832U ({vid:04x}:{pid:04x})"));

        let dev = dev_info
            .open()
            .wait()
            .map_err(|e| format!("Failed to open USB device {vid:04x}:{pid:04x}: {e}"))?;

        let iface = dev
            .detach_and_claim_interface(0)
            .wait()
            .map_err(|e| format!("Failed to detach/claim USB interface 0: {e}"))?;

        let mut r820t_regs = [0u8; 32];
        // Standard R820T2 initial register shadow (0x05..=0x1F)
        let init_vals: [u8; 27] = [
            0x83, 0x32, 0x75, 0xC0, 0x40, 0xD6, 0x6C, 0xF5, 0x63, 0x75, 0x68, 0x6C, 0x83, 0x80,
            0x00, 0x0F, 0x00, 0xC0, 0x30, 0x48, 0xCC, 0x60, 0x00, 0x54, 0xAE, 0x4A, 0xC0,
        ];
        r820t_regs[5..32].copy_from_slice(&init_vals);

        let mut rtl = Self {
            iface,
            label,
            vendor_id: vid,
            product_id: pid,
            tuner_i2c_addr: R820T_I2C_ADDR,
            r820t_regs,
        };
        rtl.init_baseband(sample_rate_hz >= 3_000_000)?;
        rtl.set_sample_rate(sample_rate_hz)?;
        rtl.set_i2c_repeater(true)?;
        rtl.detect_r82xx_i2c_addr()?;
        rtl.r820t2_init()?;
        rtl.r820t2_set_freq(center_freq_hz)?;
        rtl.r820t2_set_gain(rf_gain_db)?;
        rtl.set_i2c_repeater(false)?;
        rtl.reset_buffer()?;
        Ok(rtl)
    }

    fn write_array(&self, block: u16, addr: u16, data: &[u8]) -> Result<(), String> {
        let index = (block << 8) | 0x10;
        self.iface
            .control_out(
                ControlOut {
                    control_type: ControlType::Vendor,
                    recipient: Recipient::Device,
                    request: 0,
                    value: addr,
                    index,
                    data,
                },
                CTRL_TIMEOUT,
            )
            .wait()
            .map(|_| ())
            .map_err(|e| format!("USB control_out failed (addr=0x{addr:04x}): {e}"))
    }

    fn write_reg(&self, block: u16, addr: u16, val: u16, len: usize) -> Result<(), String> {
        let data = if len == 1 {
            vec![(val & 0xFF) as u8]
        } else {
            vec![((val >> 8) & 0xFF) as u8, (val & 0xFF) as u8]
        };
        self.write_array(block, addr, &data)
    }

    fn demod_write_reg(&self, page: u16, addr: u16, val: u16, len: usize) -> Result<(), String> {
        let index = 0x10 | page;
        let addr_shifted = (addr << 8) | 0x20;
        let data = if len == 1 {
            vec![(val & 0xFF) as u8]
        } else {
            vec![((val >> 8) & 0xFF) as u8, (val & 0xFF) as u8]
        };
        self.iface
            .control_out(
                ControlOut {
                    control_type: ControlType::Vendor,
                    recipient: Recipient::Device,
                    request: 0,
                    value: addr_shifted,
                    index,
                    data: &data,
                },
                CTRL_TIMEOUT,
            )
            .wait()
            .map(|_| ())
            .map_err(|e| format!("USB demod_write_reg failed (page={page}, addr=0x{addr:02x}): {e}"))?;
        // Read-back flush on page 0x0A, addr 0x01
        let _ = self
            .iface
            .control_in(
                ControlIn {
                    control_type: ControlType::Vendor,
                    recipient: Recipient::Device,
                    request: 0,
                    value: 0x0120,
                    index: 0x0A,
                    length: 1,
                },
                CTRL_TIMEOUT,
            )
            .wait();
        Ok(())
    }

    fn set_i2c_repeater(&self, on: bool) -> Result<(), String> {
        self.demod_write_reg(1, 0x01, if on { 0x18 } else { 0x10 }, 1)
    }

    fn i2c_read_reg(&self, i2c_addr: u16, reg: u8) -> Result<u8, String> {
        let index_w = (IICB << 8) | 0x10;
        self.iface
            .control_out(
                ControlOut {
                    control_type: ControlType::Vendor,
                    recipient: Recipient::Device,
                    request: 0,
                    value: i2c_addr,
                    index: index_w,
                    data: &[reg],
                },
                CTRL_TIMEOUT,
            )
            .wait()
            .map_err(|e| format!("I2C reg select failed (addr=0x{i2c_addr:04x}): {e}"))?;

        let index_r = IICB << 8;
        let buf = self
            .iface
            .control_in(
                ControlIn {
                    control_type: ControlType::Vendor,
                    recipient: Recipient::Device,
                    request: 0,
                    value: i2c_addr,
                    index: index_r,
                    length: 1,
                },
                CTRL_TIMEOUT,
            )
            .wait()
            .map_err(|e| format!("I2C read failed (addr=0x{i2c_addr:04x}): {e}"))?;
        Ok(buf.first().copied().unwrap_or(0))
    }

    fn detect_r82xx_i2c_addr(&mut self) -> Result<(), String> {
        for addr in [R820T_I2C_ADDR, R828D_I2C_ADDR] {
            if let Ok(val) = self.i2c_read_reg(addr, 0x00) {
                if val == 0x69 {
                    self.tuner_i2c_addr = addr;
                    return Ok(());
                }
            }
        }
        Err("No R820T2 (0x34) or R828D (0x74) tuner responded with chip ID 0x69 on RTL2832U I2C bus".to_string())
    }

    fn r82xx_write_reg(&mut self, reg: u8, val: u8) -> Result<(), String> {
        let idx = usize::from(reg);
        if idx < self.r820t_regs.len() {
            self.r820t_regs[idx] = val;
        }
        self.write_array(IICB, self.tuner_i2c_addr, &[reg, val])
    }

    fn r82xx_write_masked(&mut self, reg: u8, val: u8, mask: u8) -> Result<(), String> {
        let cur = self.r820t_regs.get(usize::from(reg)).copied().unwrap_or(0);
        let next = (cur & !mask) | (val & mask);
        self.r82xx_write_reg(reg, next)
    }

    fn init_baseband(&self, wideband_fold: bool) -> Result<(), String> {
        self.write_reg(USBB, USB_SYSCTL, 0x09, 1)?;
        self.write_reg(USBB, USB_EPA_MAXPKT, 0x0002, 2)?;
        self.write_reg(USBB, USB_EPA_CTL, 0x1002, 2)?;
        self.write_reg(SYSB, DEMOD_CTL_1, 0x22, 1)?;
        self.write_reg(SYSB, DEMOD_CTL, 0xE8, 1)?;
        self.demod_write_reg(1, 0x01, 0x14, 1)?;
        self.demod_write_reg(1, 0x01, 0x10, 1)?;
        self.demod_write_reg(1, 0x15, 0x00, 1)?;
        self.demod_write_reg(1, 0x16, 0x0000, 2)?;
        for i in 0..6 {
            self.demod_write_reg(1, 0x16 + i, 0x00, 1)?;
        }
        // Standard 16-tap RTL2832U anti-alias FIR vs. wideband all-pass delta FIR for 3.2 MS/s
        // intentional 2-fold spectral aliasing of 6 MHz ATSC 1.0 channels.
        const STD_FIR: [u8; 20] = [
            0xCA, 0xDC, 0xD7, 0xD8, 0xE0, 0xF2, 0x0E, 0x35, 0x06, 0x50, 0x9C, 0x0D, 0x71, 0x11,
            0x14, 0x71, 0x74, 0x19, 0x41, 0xA5,
        ];
        const WIDEBAND_FOLD_FIR: [u8; 20] = [
            0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00, 0x40, 0x00,
        ];
        let fir = if wideband_fold { &WIDEBAND_FOLD_FIR } else { &STD_FIR };
        for (i, &c) in fir.iter().enumerate() {
            self.demod_write_reg(1, 0x1C + i as u16, u16::from(c), 1)?;
        }
        // Zero-IF / R820T2 3.57 MHz IF mode + spectrum inversion
        self.demod_write_reg(0, 0x19, 0x05, 1)?;
        self.demod_write_reg(1, 0x93, 0xF0, 1)?;
        self.demod_write_reg(1, 0x94, 0x0F, 1)?;
        self.demod_write_reg(1, 0x11, 0x00, 1)?;
        self.demod_write_reg(1, 0x04, 0x00, 1)?;
        self.demod_write_reg(0, 0x61, 0x60, 1)?;
        self.demod_write_reg(0, 0x06, 0x80, 1)?;
        self.demod_write_reg(1, 0xB1, 0x1B, 1)?;
        self.demod_write_reg(0, 0x0D, 0x83, 1)?;
        // Set IF frequency (3.57 MHz)
        let if_val = ((R820T_IF_FREQ_HZ * (1 << 22)) / XTAL_FREQ_HZ) as i64;
        let if_neg = (-if_val) & 0x3F_FFFF;
        self.demod_write_reg(1, 0x19, ((if_neg >> 16) & 0x3F) as u16, 1)?;
        self.demod_write_reg(1, 0x1A, ((if_neg >> 8) & 0xFF) as u16, 1)?;
        self.demod_write_reg(1, 0x1B, (if_neg & 0xFF) as u16, 1)?;
        Ok(())
    }

    fn r820t2_init(&mut self) -> Result<(), String> {
        let init_regs: [(u8, u8); 27] = [
            (0x05, 0x83), (0x06, 0x32), (0x07, 0x75), (0x08, 0xC0), (0x09, 0x40),
            (0x0A, 0xD6), (0x0B, 0x6C), (0x0C, 0xF5), (0x0D, 0x63), (0x0E, 0x75),
            (0x0F, 0x68), (0x10, 0x6C), (0x11, 0x83), (0x12, 0x80), (0x13, 0x00),
            (0x14, 0x0F), (0x15, 0x00), (0x16, 0xC0), (0x17, 0x30), (0x18, 0x48),
            (0x19, 0xCC), (0x1A, 0x60), (0x1B, 0x00), (0x1C, 0x54), (0x1D, 0xAE),
            (0x1E, 0x4A), (0x1F, 0xC0),
        ];
        for (r, v) in init_regs {
            self.r82xx_write_reg(r, v)?;
        }
        // Standard DVB-T / broadband 6 MHz IF filter settings
        self.r82xx_write_masked(0x0A, 0x0F, 0x0F)?;
        self.r82xx_write_masked(0x0B, 0x60, 0xEF)?;
        self.r82xx_write_masked(0x0C, 0x0B, 0x0F)?;
        Ok(())
    }

    fn r820t2_set_freq(&mut self, freq_hz: u64) -> Result<(), String> {
        let lo_freq = freq_hz.saturating_add(R820T_IF_FREQ_HZ);
        let mut mix_div: u64 = 2;
        let mut div_num: u8 = 0;
        while mix_div <= 64 {
            if lo_freq * mix_div >= 1_770_000_000 {
                break;
            }
            mix_div *= 2;
            div_num += 1;
        }
        self.r82xx_write_masked(0x10, div_num << 5, 0xE0)?;
        let vco_freq = lo_freq * mix_div;
        let nint = (vco_freq / (2 * XTAL_FREQ_HZ)) as u16;
        let vco_fra = vco_freq % (2 * XTAL_FREQ_HZ);
        let sdm = ((vco_fra << 16) / (2 * XTAL_FREQ_HZ)) as u16;
        let ni = ((nint.saturating_sub(13)) / 4) as u8;
        let si = ((nint.saturating_sub(13)) % 4) as u8;
        self.r82xx_write_reg(0x14, ni.wrapping_add(si << 6))?;
        self.r82xx_write_masked(0x12, if sdm == 0 { 0x08 } else { 0x00 }, 0x08)?;
        self.r82xx_write_reg(0x15, (sdm & 0xFF) as u8)?;
        self.r82xx_write_reg(0x16, ((sdm >> 8) & 0xFF) as u8)?;
        Ok(())
    }

    fn r820t2_set_gain(&mut self, gain_db: f32) -> Result<(), String> {
        let idx = ((gain_db.clamp(0.0, 49.6) / 49.6) * 15.0).round() as u8;
        self.r82xx_write_masked(0x05, 0x10, 0x10)?; // manual LNA
        self.r82xx_write_masked(0x07, 0x00, 0x10)?; // manual mixer
        self.r82xx_write_masked(0x05, idx & 0x0F, 0x0F)?;
        self.r82xx_write_masked(0x07, idx & 0x0F, 0x0F)?;
        self.r82xx_write_masked(0x0C, idx & 0x0F, 0x0F)?;
        Ok(())
    }

    fn set_sample_rate(&self, fs_hz: u32) -> Result<(), String> {
        let fs = u64::from(fs_hz.clamp(225_001, 3_200_000));
        let rsamp_ratio = ((XTAL_FREQ_HZ << 22) / fs) & 0x0FFF_FFFC;
        self.demod_write_reg(1, 0x9F, ((rsamp_ratio >> 16) & 0xFFFF) as u16, 2)?;
        self.demod_write_reg(1, 0xA1, (rsamp_ratio & 0xFFFF) as u16, 2)?;
        // Reset demod
        self.demod_write_reg(1, 0x01, 0x14, 1)?;
        self.demod_write_reg(1, 0x01, 0x10, 1)?;
        Ok(())
    }

    fn reset_buffer(&self) -> Result<(), String> {
        self.write_reg(USBB, USB_EPA_CTL, 0x1002, 2)?;
        self.write_reg(USBB, USB_EPA_CTL, 0x0000, 2)?;
        Ok(())
    }

    pub fn into_reader(self) -> Result<Box<dyn Read + Send>, String> {
        let ep = self
            .iface
            .endpoint::<Bulk, In>(0x81)
            .map_err(|e| format!("Failed to open bulk-in endpoint 0x81: {e}"))?;
        Ok(Box::new(ep.reader(16_384)))
    }
}
