use std::path::Path;

use rusqlite::{Connection, params};
use serde::{Deserialize, Serialize};

/// Persisted simulation run record (reusing `rusqlite` bundled pattern from `signals-tvtuner`).
#[derive(Clone, Debug, Serialize, Deserialize, PartialEq)]
pub struct SimulationRunRecord {
    pub id: i64,
    pub simulator_id: String,
    pub model_name: String,
    pub timestamp_utc: String,
    pub params_json: String,
    pub summary_json: String,
    pub media_path: Option<String>,
}

pub struct SimultrDb {
    conn: Connection,
}

impl SimultrDb {
    pub fn open_in_memory() -> rusqlite::Result<Self> {
        let conn = Connection::open_in_memory()?;
        let db = Self { conn };
        db.init_schema()?;
        Ok(db)
    }

    pub fn open_file(path: impl AsRef<Path>) -> rusqlite::Result<Self> {
        let conn = Connection::open(path)?;
        let _ = conn.pragma_update(None, "journal_mode", "WAL");
        let db = Self { conn };
        db.init_schema()?;
        Ok(db)
    }

    fn init_schema(&self) -> rusqlite::Result<()> {
        self.conn.execute_batch(
            "CREATE TABLE IF NOT EXISTS simulation_runs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                simulator_id TEXT NOT NULL,
                model_name TEXT NOT NULL,
                timestamp_utc TEXT NOT NULL,
                params_json TEXT NOT NULL,
                summary_json TEXT NOT NULL,
                media_path TEXT
            );
            CREATE INDEX IF NOT EXISTS idx_sim_runs_sim_id ON simulation_runs(simulator_id);
            CREATE TABLE IF NOT EXISTS scalar_telemetry (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                run_id INTEGER NOT NULL,
                metric_name TEXT NOT NULL,
                metric_value REAL NOT NULL,
                FOREIGN KEY(run_id) REFERENCES simulation_runs(id) ON DELETE CASCADE
            );",
        )
    }

    pub fn insert_run(
        &self,
        simulator_id: &str,
        model_name: &str,
        timestamp_utc: &str,
        params_json: &str,
        summary_json: &str,
        media_path: Option<&str>,
    ) -> rusqlite::Result<i64> {
        self.conn.execute(
            "INSERT INTO simulation_runs (simulator_id, model_name, timestamp_utc, params_json, summary_json, media_path)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            params![
                simulator_id,
                model_name,
                timestamp_utc,
                params_json,
                summary_json,
                media_path
            ],
        )?;
        Ok(self.conn.last_insert_rowid())
    }

    pub fn insert_telemetry(
        &self,
        run_id: i64,
        metric_name: &str,
        metric_value: f64,
    ) -> rusqlite::Result<()> {
        self.conn.execute(
            "INSERT INTO scalar_telemetry (run_id, metric_name, metric_value) VALUES (?1, ?2, ?3)",
            params![run_id, metric_name, metric_value],
        )?;
        Ok(())
    }

    pub fn list_runs(&self, simulator_id: Option<&str>) -> rusqlite::Result<Vec<SimulationRunRecord>> {
        let map_row = |row: &rusqlite::Row<'_>| {
            Ok(SimulationRunRecord {
                id: row.get(0)?,
                simulator_id: row.get(1)?,
                model_name: row.get(2)?,
                timestamp_utc: row.get(3)?,
                params_json: row.get(4)?,
                summary_json: row.get(5)?,
                media_path: row.get(6)?,
            })
        };
        if let Some(sim_id) = simulator_id {
            let mut stmt = self.conn.prepare(
                "SELECT id, simulator_id, model_name, timestamp_utc, params_json, summary_json, media_path
                 FROM simulation_runs WHERE simulator_id = ?1 ORDER BY id DESC",
            )?;
            let rows = stmt.query_map(params![sim_id], map_row)?;
            rows.collect()
        } else {
            let mut stmt = self.conn.prepare(
                "SELECT id, simulator_id, model_name, timestamp_utc, params_json, summary_json, media_path
                 FROM simulation_runs ORDER BY id DESC",
            )?;
            let rows = stmt.query_map([], map_row)?;
            rows.collect()
        }
    }

    pub fn get_telemetry(&self, run_id: i64) -> rusqlite::Result<Vec<(String, f64)>> {
        let mut stmt = self.conn.prepare(
            "SELECT metric_name, metric_value FROM scalar_telemetry WHERE run_id = ?1 ORDER BY id ASC",
        )?;
        let rows = stmt.query_map(params![run_id], |row| Ok((row.get(0)?, row.get(1)?)))?;
        rows.collect()
    }
}
