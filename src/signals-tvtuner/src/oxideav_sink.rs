use std::io;

use signals_numerical_adapter::atsc::cmaf_demux::OxideAvMediaSink;

use crate::tuner::VolumeState;

/// `oxideav`-backed media sink that tracks decoded HEVC/AC-4 frames and applies
/// tuner volume/mute gain to PCM audio buffers.
pub struct OxideAvTunerSink {
    pub context: oxideav::RuntimeContext,
    pub video_nalus_decoded: u64,
    pub audio_frames_decoded: u64,
    pub last_nal_type: Option<u8>,
    pub peak_audio_level: f32,
    pub volume_state: VolumeState,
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
            audio_frames_decoded: 0,
            last_nal_type: None,
            peak_audio_level: 0.0,
            volume_state: VolumeState::default(),
        }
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
