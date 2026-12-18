use serde::{Deserialize, Serialize};
use signals_numerical_adapter::atsc::single_stick::{
    decode_cu8_iq, R820T2SingleStickConfig, SingleStickAliasedDecoder,
};

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WebUsbDeviceFilter {
    pub vendor_id: u16,
    pub product_id: u16,
    pub label: &'static str,
}

pub const SUPPORTED_WEBUSB_FILTERS: &[WebUsbDeviceFilter] = &[
    WebUsbDeviceFilter {
        vendor_id: 0x0BDA,
        product_id: 0x2838,
        label: "RTL-SDR (RTL2832U / R820T2)",
    },
    WebUsbDeviceFilter {
        vendor_id: 0x0BDA,
        product_id: 0x2832,
        label: "RTL-SDR (RTL2832U)",
    },
    WebUsbDeviceFilter {
        vendor_id: 0x1D50,
        product_id: 0x6089,
        label: "HackRF One",
    },
    WebUsbDeviceFilter {
        vendor_id: 0x1D50,
        product_id: 0x60A1,
        label: "Airspy R2 / Mini",
    },
];

pub fn identify_webusb_device(vendor_id: u16, product_id: u16) -> Option<&'static str> {
    SUPPORTED_WEBUSB_FILTERS
        .iter()
        .find(|f| f.vendor_id == vendor_id && f.product_id == product_id)
        .map(|f| f.label)
}

#[derive(Clone, Debug, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WebUsbCu8Request {
    pub samples_cu8: Vec<u8>,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WebUsbIngestResponse {
    pub samples_decoded: usize,
    pub q4_residual_before: f64,
    pub q4_residual_after: f64,
    pub qci_asymmetry: f64,
    pub erasures_flagged: usize,
    pub ts_sync_ok: bool,
}

/// Process raw `.cu8` IQ bytes streamed from browser WebUSB (`navigator.usb`).
pub fn ingest_webusb_cu8(raw_cu8: &[u8]) -> WebUsbIngestResponse {
    let iq = decode_cu8_iq(raw_cu8);
    let mut dec = SingleStickAliasedDecoder::new(R820T2SingleStickConfig::default());
    dec.on_field_sync();
    let mut ts_out = Vec::with_capacity(188);
    let res = dec.decode_segment(&iq, &mut ts_out);
    WebUsbIngestResponse {
        samples_decoded: iq.len(),
        q4_residual_before: res.q4_residual_before,
        q4_residual_after: res.q4_residual_after,
        qci_asymmetry: res.qci_asymmetry,
        erasures_flagged: res.erasures_flagged,
        ts_sync_ok: res.ts_sync_ok,
    }
}
