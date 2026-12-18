use serde::Serialize;
use std::collections::VecDeque;
use std::sync::atomic::{AtomicU8, Ordering};
use std::sync::{Mutex, OnceLock};
use std::time::{SystemTime, UNIX_EPOCH};

#[derive(Copy, Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize)]
#[serde(rename_all = "lowercase")]
#[repr(u8)]
pub enum LogLevel {
    Error = 1,
    Warn = 2,
    Info = 3,
    Debug = 4,
    Trace = 5,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LogEntry {
    pub timestamp_ms: u64,
    pub level: LogLevel,
    pub message: String,
}

static MAX_LOG_LEVEL: AtomicU8 = AtomicU8::new(LogLevel::Info as u8);
static LOG_BUFFER: OnceLock<Mutex<VecDeque<LogEntry>>> = OnceLock::new();
const MAX_LOG_ENTRIES: usize = 500;

fn log_buffer() -> &'static Mutex<VecDeque<LogEntry>> {
    LOG_BUFFER.get_or_init(|| Mutex::new(VecDeque::with_capacity(MAX_LOG_ENTRIES)))
}

pub fn parse_log_level(s: &str) -> Option<LogLevel> {
    match s.trim().to_ascii_lowercase().as_str() {
        "error" => Some(LogLevel::Error),
        "warn" | "warning" => Some(LogLevel::Warn),
        "info" => Some(LogLevel::Info),
        "debug" => Some(LogLevel::Debug),
        "trace" => Some(LogLevel::Trace),
        _ => None,
    }
}

pub fn set_log_level(level: LogLevel) {
    MAX_LOG_LEVEL.store(level as u8, Ordering::Relaxed);
}

pub fn current_log_level() -> LogLevel {
    match MAX_LOG_LEVEL.load(Ordering::Relaxed) {
        1 => LogLevel::Error,
        2 => LogLevel::Warn,
        3 => LogLevel::Info,
        4 => LogLevel::Debug,
        _ => LogLevel::Trace,
    }
}

pub fn init_log_from_env() {
    if let Ok(val) = std::env::var("TVTUNER_LOG").or_else(|_| std::env::var("RUST_LOG")) {
        if let Some(lvl) = parse_log_level(&val) {
            set_log_level(lvl);
        }
    }
}

#[inline]
pub fn log_enabled(level: LogLevel) -> bool {
    (level as u8) <= MAX_LOG_LEVEL.load(Ordering::Relaxed)
}

pub fn record_log(level: LogLevel, message: String) {
    let timestamp_ms = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as u64)
        .unwrap_or(0);
    if let Ok(mut buf) = log_buffer().lock() {
        if buf.len() >= MAX_LOG_ENTRIES {
            buf.pop_front();
        }
        buf.push_back(LogEntry {
            timestamp_ms,
            level,
            message,
        });
    }
}

pub fn get_logs() -> Vec<LogEntry> {
    log_buffer()
        .lock()
        .map(|b| b.iter().cloned().collect())
        .unwrap_or_default()
}

pub fn clear_logs() {
    if let Ok(mut buf) = log_buffer().lock() {
        buf.clear();
    }
}

#[macro_export]
macro_rules! tuner_log {
    ($level:expr, $($arg:tt)*) => {{
        if $crate::logging::log_enabled($level) {
            let tag = match $level {
                $crate::logging::LogLevel::Error => "ERROR",
                $crate::logging::LogLevel::Warn => "WARN",
                $crate::logging::LogLevel::Info => "INFO",
                $crate::logging::LogLevel::Debug => "DEBUG",
                $crate::logging::LogLevel::Trace => "TRACE",
            };
            let msg = format!("{}", format_args!($($arg)*));
            eprintln!("[{tag}] {msg}");
            $crate::logging::record_log($level, msg);
        }
    }};
}
