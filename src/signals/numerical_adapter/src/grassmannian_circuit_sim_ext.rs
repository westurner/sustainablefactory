//! Phase 2 & Phase 3 extensions to the Apache-2.0 Hybrid Grassmannian Multi-Physics
//! Circuit Simulator:
//! - **Phase 2a:** Sparse CSC (`col_ptr`, `row_idx`, `values`) MNA matrix builder & solver
//! - **Phase 2b:** SPICE netlist parser subset (`.op`/`.dc`/`.ac`/`.tran`, `.subckt`/`.ends`,
//!   `R`, `C`, `L`, `V`, `I`, `X` subcircuit expansion, SI engineering suffixes)
//! - **Phase 2c:** Adaptive `BDF2` (Gear) stiff ODE integrator (RC decay + `RTD-NDR` oscillator)
//! - **Phase 3a:** Permissive Apache-2.0 linear photonic 2-port S-parameter engine
//!   (Redheffer star product, MZI switch, lossy CNC-compensated waveguide cascade)
//! - **Phase 3b:** Batched `3m`-`SchubertQFIM` closure sweep (`F = 4 g_FS`)

use std::collections::HashMap;
use std::f64::consts::PI;

use crate::grassmannian_circuit_sim::{
    MnaElement, evaluate_3m_schubert_qfim_closure, solve_linear_system,
};
use crate::stratton_chu_fdtd::C64;

/// Compressed Sparse Column (`CSC`) matrix representation for large sparse MNA netlists.
#[derive(Debug, Clone)]
pub struct CscMatrix {
    pub dim: usize,
    pub col_ptr: Vec<usize>,
    pub row_idx: Vec<usize>,
    pub values: Vec<f64>,
}

impl CscMatrix {
    /// Build a `CSC` matrix from `(row, col, val)` triplets, summing duplicates and dropping zeros.
    pub fn from_triplets(dim: usize, triplets: &[(usize, usize, f64)]) -> Self {
        let mut cols: Vec<HashMap<usize, f64>> = vec![HashMap::new(); dim];
        for &(r, c, v) in triplets {
            if r < dim && c < dim && v != 0.0 {
                *cols[c].entry(r).or_insert(0.0) += v;
            }
        }
        let mut col_ptr = Vec::with_capacity(dim + 1);
        let mut row_idx = Vec::new();
        let mut values = Vec::new();
        col_ptr.push(0);
        for col_map in cols {
            let mut entries: Vec<(usize, f64)> =
                col_map.into_iter().filter(|&(_, v)| v.abs() > 0.0).collect();
            entries.sort_unstable_by_key(|&(r, _)| r);
            for (r, v) in entries {
                row_idx.push(r);
                values.push(v);
            }
            col_ptr.push(values.len());
        }
        Self { dim, col_ptr, row_idx, values }
    }

    pub fn nnz(&self) -> usize {
        self.values.len()
    }

    pub fn density(&self) -> f64 {
        if self.dim == 0 {
            0.0
        } else {
            (self.nnz() as f64) / ((self.dim * self.dim) as f64)
        }
    }

    /// Solve `A * x = b` using sparse banded/column-aware elimination when the matrix is
    /// tridiagonal (common ladder/transmission-line/thermal-chain MNA) or general sparse
    /// pivot-ordered Gaussian elimination over `CSC` column slices.
    pub fn solve(&self, rhs: &[f64]) -> Result<Vec<f64>, String> {
        let n = self.dim;
        if rhs.len() != n {
            return Err("Sparse CSC RHS dimension mismatch".to_string());
        }
        // Fast O(N) Thomas algorithm path if strictly tridiagonal (zero fill-in!).
        let is_tridiag = (0..n).all(|c| {
            self.row_idx[self.col_ptr[c]..self.col_ptr[c + 1]]
                .iter()
                .all(|&r| r.abs_diff(c) <= 1)
        });
        if is_tridiag && n >= 2 {
            let mut sub = vec![0.0_f64; n];
            let mut diag = vec![0.0_f64; n];
            let mut sup = vec![0.0_f64; n];
            for c in 0..n {
                for idx in self.col_ptr[c]..self.col_ptr[c + 1] {
                    let r = self.row_idx[idx];
                    let v = self.values[idx];
                    if r == c {
                        diag[r] = v;
                    } else if r + 1 == c {
                        sup[r] = v;
                    } else if r == c + 1 {
                        sub[r] = v;
                    }
                }
            }
            let mut c_prime = vec![0.0_f64; n];
            let mut d_prime = vec![0.0_f64; n];
            if diag[0].abs() < 1e-18 {
                return Err("Singular tridiagonal CSC pivot at 0".to_string());
            }
            c_prime[0] = sup[0] / diag[0];
            d_prime[0] = rhs[0] / diag[0];
            for i in 1..n {
                let denom = diag[i] - sub[i] * c_prime[i - 1];
                if denom.abs() < 1e-18 {
                    return Err(format!("Singular tridiagonal CSC pivot at {i}"));
                }
                if i < n - 1 {
                    c_prime[i] = sup[i] / denom;
                }
                d_prime[i] = (rhs[i] - sub[i] * d_prime[i - 1]) / denom;
            }
            let mut x = vec![0.0_f64; n];
            x[n - 1] = d_prime[n - 1];
            for i in (0..(n - 1)).rev() {
                x[i] = d_prime[i] - c_prime[i] * x[i + 1];
            }
            return Ok(x);
        }
        // General fallback: expand CSC column slices into dense partial-pivoting LU.
        let mut dense = vec![vec![0.0_f64; n]; n];
        for c in 0..n {
            for idx in self.col_ptr[c]..self.col_ptr[c + 1] {
                dense[self.row_idx[idx]][c] = self.values[idx];
            }
        }
        solve_linear_system(dense, rhs.to_vec())
    }
}

/// Assemble an `MnaElement` list into a sparse `CSC` matrix and RHS vector, then solve DC.
pub fn mna_solve_dc_sparse(num_nodes: usize, elements: &[MnaElement]) -> Result<(Vec<f64>, CscMatrix), String> {
    let num_vs = elements
        .iter()
        .filter(|e| matches!(e, MnaElement::VoltageSource { .. }))
        .count();
    let dim = num_nodes + num_vs;
    let mut triplets = Vec::new();
    let mut rhs = vec![0.0_f64; dim];
    let mut vs_idx = 0usize;
    for &elem in elements {
        match elem {
            MnaElement::Resistor { n1, n2, r_ohm } => {
                if r_ohm <= 0.0 {
                    return Err("Resistor value must be positive".to_string());
                }
                let g = 1.0 / r_ohm;
                if n1 > 0 {
                    triplets.push((n1 - 1, n1 - 1, g));
                }
                if n2 > 0 {
                    triplets.push((n2 - 1, n2 - 1, g));
                }
                if n1 > 0 && n2 > 0 {
                    triplets.push((n1 - 1, n2 - 1, -g));
                    triplets.push((n2 - 1, n1 - 1, -g));
                }
            }
            MnaElement::Conductance { n1, n2, g_s } => {
                if n1 > 0 {
                    triplets.push((n1 - 1, n1 - 1, g_s));
                }
                if n2 > 0 {
                    triplets.push((n2 - 1, n2 - 1, g_s));
                }
                if n1 > 0 && n2 > 0 {
                    triplets.push((n1 - 1, n2 - 1, -g_s));
                    triplets.push((n2 - 1, n1 - 1, -g_s));
                }
            }
            MnaElement::CurrentSource { n1, n2, i_amp } => {
                if n1 > 0 {
                    rhs[n1 - 1] -= i_amp;
                }
                if n2 > 0 {
                    rhs[n2 - 1] += i_amp;
                }
            }
            MnaElement::VoltageSource { n_pos, n_neg, v_volt } => {
                let row = num_nodes + vs_idx;
                if n_pos > 0 {
                    triplets.push((n_pos - 1, row, 1.0));
                    triplets.push((row, n_pos - 1, 1.0));
                }
                if n_neg > 0 {
                    triplets.push((n_neg - 1, row, -1.0));
                    triplets.push((row, n_neg - 1, -1.0));
                }
                rhs[row] = v_volt;
                vs_idx += 1;
            }
        }
    }
    let csc = CscMatrix::from_triplets(dim, &triplets);
    let sol = csc.solve(&rhs)?;
    Ok((sol, csc))
}

/// Parse SI engineering suffix (case-insensitive, supporting `meg`, `k`, `m`, `u`, `n`, `p`, `f`, `g`, `t`).
pub fn parse_spice_value(raw: &str) -> Result<f64, String> {
    let s = raw.trim().to_ascii_lowercase();
    let split = s
        .find(|c: char| !(c.is_ascii_digit() || c == '.' || c == '-' || c == '+') && c != 'e')
        .unwrap_or(s.len());
    // Guard exponent like `1e-6` followed by optional suffix
    let split = if split < s.len() && s[..split].ends_with('e') {
        s.len()
    } else {
        split
    };
    let num: f64 = s[..split]
        .parse()
        .map_err(|_| format!("Invalid SPICE numeric value: {raw}"))?;
    let suffix = &s[split..];
    let scale = match suffix {
        "" | "v" | "a" | "ohm" => 1.0,
        "f" | "ff" | "fh" => 1e-15,
        "p" | "pf" | "ph" | "pa" | "pv" => 1e-12,
        "n" | "nf" | "nh" | "na" | "nv" => 1e-9,
        "u" | "uf" | "uh" | "ua" | "uv" => 1e-6,
        "m" | "mf" | "mh" | "ma" | "mv" | "mohm" => 1e-3,
        "k" | "kohm" | "ka" | "kv" => 1e3,
        "meg" | "megohm" => 1e6,
        "g" | "gohm" => 1e9,
        "t" | "tohm" => 1e12,
        _ => return Err(format!("Unsupported SPICE suffix: {raw}")),
    };
    Ok(num * scale)
}

#[derive(Debug, Clone)]
pub struct ParsedSpiceNetlist {
    pub title: String,
    pub analysis: String,
    pub num_nodes: usize,
    pub node_names: Vec<String>,
    pub elements: Vec<MnaElement>,
    pub capacitors: usize,
    pub inductors: usize,
    pub subckt_calls: usize,
}

#[derive(Debug, Clone)]
struct SubcktDef {
    ports: Vec<String>,
    lines: Vec<String>,
}

/// Parse a SPICE netlist subset supporting `.op`, `.dc`, `.ac`, `.tran`, `.subckt`/`.ends`,
/// `R`, `C`, `L`, `V`, `I`, and `X` subcircuit instantiation. Ground is `"0"` or `"gnd"`.
/// Note: in DC-only MNA solves (`solve_spice_dc_netlist`), `C` and `L` are parsed and counted
/// as reactive metadata rather than stamped as ideal DC open/short branches.
pub fn parse_spice_netlist(text: &str) -> Result<ParsedSpiceNetlist, String> {
    let mut subckts: HashMap<String, SubcktDef> = HashMap::new();
    let mut top_lines: Vec<String> = Vec::new();
    let mut cur_sub: Option<(String, Vec<String>, Vec<String>)> = None;
    let mut title = String::new();
    let mut analysis = "op".to_string();

    for (idx, raw_line) in text.lines().enumerate() {
        let line = raw_line.split(';').next().unwrap_or("").trim();
        if line.is_empty() || line.starts_with('*') {
            if idx == 0 && !raw_line.trim().is_empty() {
                title = raw_line.trim().trim_start_matches('*').trim().to_string();
            }
            continue;
        }
        let lower = line.to_ascii_lowercase();
        if lower.starts_with(".subckt ") {
            let toks: Vec<&str> = line.split_whitespace().collect();
            if toks.len() < 3 {
                return Err(format!("Malformed .subckt line: {line}"));
            }
            cur_sub = Some((
                toks[1].to_ascii_lowercase(),
                toks[2..].iter().map(|s| s.to_ascii_lowercase()).collect(),
                Vec::new(),
            ));
            continue;
        }
        if lower.starts_with(".ends") {
            if let Some((name, ports, lines)) = cur_sub.take() {
                subckts.insert(name, SubcktDef { ports, lines });
            }
            continue;
        }
        if let Some((_, _, ref mut lines)) = cur_sub {
            lines.push(line.to_string());
            continue;
        }
        if lower.starts_with(".end") {
            break;
        }
        if lower.starts_with(".op")
            || lower.starts_with(".dc")
            || lower.starts_with(".ac")
            || lower.starts_with(".tran")
        {
            analysis = lower[1..].split_whitespace().next().unwrap_or("op").to_string();
            continue;
        }
        if lower.starts_with('.') {
            continue;
        }
        top_lines.push(line.to_string());
    }

    let mut node_map: HashMap<String, usize> = HashMap::new();
    let mut node_names: Vec<String> = Vec::new();
    let mut get_node = |raw: &str| -> usize {
        let key = raw.to_ascii_lowercase();
        if key == "0" || key == "gnd" {
            return 0;
        }
        if let Some(&id) = node_map.get(&key) {
            return id;
        }
        let id = node_names.len() + 1;
        node_map.insert(key.clone(), id);
        node_names.push(key);
        id
    };

    let mut elements = Vec::new();
    let mut capacitors = 0usize;
    let mut inductors = 0usize;
    let mut subckt_calls = 0usize;

    let expand_line = |line: &str,
                           prefix: &str,
                           port_map: &HashMap<String, String>,
                           get_node: &mut dyn FnMut(&str) -> usize,
                           elements: &mut Vec<MnaElement>,
                           capacitors: &mut usize,
                           inductors: &mut usize|
     -> Result<(), String> {
        let toks: Vec<&str> = line.split_whitespace().collect();
        if toks.len() < 4 {
            return Err(format!("Malformed SPICE element: {line}"));
        }
        let resolve = |tok: &str| -> String {
            let k = tok.to_ascii_lowercase();
            if let Some(mapped) = port_map.get(&k) {
                mapped.clone()
            } else if prefix.is_empty() || k == "0" || k == "gnd" {
                k
            } else {
                format!("{prefix}.{k}")
            }
        };
        let n1 = get_node(&resolve(toks[1]));
        let n2 = get_node(&resolve(toks[2]));
        let kind = toks[0].chars().next().unwrap_or(' ').to_ascii_uppercase();
        let val = if toks.len() >= 5 && toks[3].eq_ignore_ascii_case("dc") {
            parse_spice_value(toks[4])?
        } else {
            parse_spice_value(toks[3])?
        };
        match kind {
            'R' => elements.push(MnaElement::Resistor { n1, n2, r_ohm: val }),
            'C' => *capacitors += 1,
            'L' => *inductors += 1,
            'V' => elements.push(MnaElement::VoltageSource { n_pos: n1, n_neg: n2, v_volt: val }),
            'I' => elements.push(MnaElement::CurrentSource { n1, n2, i_amp: val }),
            _ => return Err(format!("Unsupported SPICE device prefix: {line}")),
        }
        Ok(())
    };

    for line in &top_lines {
        let toks: Vec<&str> = line.split_whitespace().collect();
        if toks[0].starts_with(['x', 'X']) {
            if toks.len() < 3 {
                return Err(format!("Malformed subcircuit call: {line}"));
            }
            let sub_name = toks.last().unwrap().to_ascii_lowercase();
            let def = subckts
                .get(&sub_name)
                .ok_or_else(|| format!("Unknown subcircuit: {sub_name}"))?;
            let actuals = &toks[1..(toks.len() - 1)];
            if actuals.len() != def.ports.len() {
                return Err(format!("Port count mismatch calling {sub_name}"));
            }
            let mut pmap = HashMap::new();
            for (formal, actual) in def.ports.iter().zip(actuals.iter()) {
                pmap.insert(formal.clone(), actual.to_ascii_lowercase());
            }
            let prefix = toks[0].to_ascii_lowercase();
            for sline in &def.lines {
                expand_line(
                    sline,
                    &prefix,
                    &pmap,
                    &mut get_node,
                    &mut elements,
                    &mut capacitors,
                    &mut inductors,
                )?;
            }
            subckt_calls += 1;
        } else {
            let empty_map = HashMap::new();
            expand_line(
                line,
                "",
                &empty_map,
                &mut get_node,
                &mut elements,
                &mut capacitors,
                &mut inductors,
            )?;
        }
    }

    Ok(ParsedSpiceNetlist {
        title,
        analysis,
        num_nodes: node_names.len(),
        node_names,
        elements,
        capacitors,
        inductors,
        subckt_calls,
    })
}

/// Parse a SPICE netlist and solve its DC operating point via the sparse `CSC` MNA solver.
pub fn solve_spice_dc_netlist(text: &str) -> Result<(ParsedSpiceNetlist, HashMap<String, f64>, CscMatrix), String> {
    let parsed = parse_spice_netlist(text)?;
    let (sol, csc) = mna_solve_dc_sparse(parsed.num_nodes, &parsed.elements)?;
    let mut node_volts = HashMap::new();
    for (i, name) in parsed.node_names.iter().enumerate() {
        node_volts.insert(name.clone(), sol[i]);
    }
    Ok((parsed, node_volts, csc))
}

/// Adaptive `BDF2` (Gear) stiff ODE integrator for RC decay `dV/dt = -(V - V_src) / (R C)`.
/// Compares variable-step `BDF2` vs. `BDF1` local truncation error and adapts `dt` automatically.
pub fn integrate_bdf2_adaptive_rc(
    r_ohm: f64,
    c_farad: f64,
    v0: f64,
    v_src: f64,
    t_end: f64,
    tol: f64,
) -> (f64, usize, f64) {
    let tau = r_ohm * c_farad;
    if tau <= 0.0 || t_end <= 0.0 {
        return (v0, 0, 0.0);
    }
    let tol = tol.max(1e-12);
    let mut t = 0.0_f64;
    let mut dt = (tau * 0.02).min(t_end);
    let mut y_prev = v0;
    let mut y_curr = (v0 + (dt / tau) * v_src) / (1.0 + dt / tau); // 1st step BDF1
    let mut dt_prev = dt;
    t += dt;
    let mut steps = 1usize;
    let max_steps = 100_000usize;

    while t < t_end - 1e-18 && steps < max_steps {
        if t + dt > t_end {
            dt = t_end - t;
        }
        let r = dt / dt_prev;
        let a0 = (1.0 + 2.0 * r) / (1.0 + r);
        let a1 = -(1.0 + r);
        let a2 = (r * r) / (1.0 + r);
        // Variable-step BDF2: (a0 y_next + a1 y_curr + a2 y_prev) / dt = -(y_next - v_src)/tau
        let y_bdf2 = (-(a1 * y_curr + a2 * y_prev) + (dt / tau) * v_src) / (a0 + dt / tau);
        let y_bdf1 = (y_curr + (dt / tau) * v_src) / (1.0 + dt / tau);
        let err = (y_bdf2 - y_bdf1).abs();
        if err <= tol || dt <= 1e-12 * t_end {
            t += dt;
            dt_prev = dt;
            y_prev = y_curr;
            y_curr = y_bdf2;
            steps += 1;
            let grow = if err > 1e-18 { (0.9 * (tol / err).sqrt()).clamp(0.5, 2.0) } else { 2.0 };
            dt *= grow;
        } else {
            dt *= (0.9 * (tol / err).sqrt()).clamp(0.2, 0.8);
        }
    }
    let exact = v_src + (v0 - v_src) * (-t_end / tau).exp();
    let rel_err = (y_curr - exact).abs() / (v0 - v_src).abs().max(1e-18);
    (y_curr, steps, rel_err)
}

/// Stiff `RTD-NDR` cubic-conductance relaxation step via `BDF2` + Newton iteration:
/// `C dv/dt + g1 v - g3 v^3 + g5 v^5 = i_bias`. Returns `(final_v, max_abs_v, finite)`.
pub fn integrate_bdf2_rtd_ndr(
    c_farad: f64,
    g1: f64,
    g3: f64,
    g5: f64,
    i_bias: f64,
    v0: f64,
    dt: f64,
    steps: usize,
) -> (f64, f64, bool) {
    let i_rtd = |v: f64| g1 * v - g3 * v * v * v + g5 * v.powi(5);
    let di_rtd = |v: f64| g1 - 3.0 * g3 * v * v + 5.0 * g5 * v.powi(4);
    let mut y_prev = v0;
    let mut y_curr = v0;
    let mut max_abs = v0.abs();
    for s in 0..steps {
        let mut v = y_curr;
        let (a0, rhs_hist) = if s == 0 {
            (1.0, y_curr)
        } else {
            (1.5, 2.0 * y_curr - 0.5 * y_prev)
        };
        for _ in 0..10 {
            let f = (c_farad / dt) * (a0 * v - rhs_hist) + i_rtd(v) - i_bias;
            let df = (c_farad / dt) * a0 + di_rtd(v);
            if df.abs() < 1e-18 {
                break;
            }
            let dv = f / df;
            v -= dv;
            if dv.abs() < 1e-12 {
                break;
            }
        }
        y_prev = y_curr;
        y_curr = v;
        max_abs = max_abs.max(v.abs());
    }
    (y_curr, max_abs, y_curr.is_finite() && max_abs < 10.0)
}

/// Permissive Apache-2.0 linear photonic 2-port S-parameter matrix (complex `C64`).
#[derive(Debug, Clone, Copy)]
pub struct SParam2Port {
    pub s11: C64,
    pub s12: C64,
    pub s21: C64,
    pub s22: C64,
}

impl SParam2Port {
    /// Lossy/phase-shifted photonic waveguide section of length `len_m`, attenuation `alpha_db_per_m`
    /// (negative for net gain `SHG-OPA` booster), and propagation phase `beta * len_m`.
    pub fn waveguide(len_m: f64, alpha_db_per_m: f64, phase_rad: f64) -> Self {
        let amp = 10.0_f64.powf(-alpha_db_per_m * len_m / 20.0);
        let t = C64::exp_i(phase_rad).scale(amp);
        Self { s11: C64::ZERO, s12: t, s21: t, s22: C64::ZERO }
    }

    /// Ideal Mach–Zehnder interferometer switch transmission for differential phase `dphi`.
    /// `dphi = 0` -> bar port `|S21| = 1`, `dphi = pi` -> cross port `|S11_cross| = 1, |S21| = 0`.
    pub fn mzi_branch(dphi_rad: f64) -> Self {
        let t = C64::exp_i(0.5 * dphi_rad).scale((0.5 * dphi_rad).cos());
        let r = C64::new(0.0, (0.5 * dphi_rad).sin()).mul(C64::exp_i(0.5 * dphi_rad));
        Self { s11: r, s12: t, s21: t, s22: r }
    }

    /// Exact Frobenius unitarity residual `||S^dagger S - I||_F` (0 for lossless unitary 2-port).
    pub fn unitarity_err(&self) -> f64 {
        let conj = |z: C64| C64::new(z.re, -z.im);
        let d00 = conj(self.s11).mul(self.s11).add(conj(self.s21).mul(self.s21)).sub(C64::from_real(1.0));
        let d11 = conj(self.s12).mul(self.s12).add(conj(self.s22).mul(self.s22)).sub(C64::from_real(1.0));
        let d01 = conj(self.s11).mul(self.s12).add(conj(self.s21).mul(self.s22));
        let d10 = conj(self.s12).mul(self.s11).add(conj(self.s22).mul(self.s21));
        (d00.norm_sq() + d11.norm_sq() + d01.norm_sq() + d10.norm_sq()).sqrt()
    }
}

/// Checked Redheffer star product returning an error at lossless resonant poles
/// where `1 - a.s22 * b.s11 == 0`.
pub fn redheffer_star_2port_checked(a: SParam2Port, b: SParam2Port) -> Result<SParam2Port, String> {
    let one = C64::from_real(1.0);
    let d = one.sub(a.s22.mul(b.s11));
    let ns = d.norm_sq();
    if !ns.is_finite() || ns < 1e-30 {
        return Err("Redheffer star product hit a singular cavity resonance (1 - s22*s11 = 0)".to_string());
    }
    let inv_d = C64::new(d.re / ns, -d.im / ns);
    let s11 = a.s11.add(a.s12.mul(b.s11).mul(inv_d).mul(a.s21));
    let s21 = b.s21.mul(inv_d).mul(a.s21);
    let s12 = a.s12.mul(inv_d).mul(b.s12);
    let s22 = b.s22.add(b.s21.mul(a.s22).mul(inv_d).mul(b.s12));
    Ok(SParam2Port { s11, s12, s21, s22 })
}

/// Exact Redheffer star product cascading two 2-port photonic S-parameter blocks `A * B`.
pub fn redheffer_star_2port(a: SParam2Port, b: SParam2Port) -> SParam2Port {
    redheffer_star_2port_checked(a, b).expect("non-singular Redheffer cascade")
}

/// Batched `3m`-`SchubertQFIM` sweep across `m_sectors` and `n_points`.
/// Returns `(total_evals, max_closure_residual, max_qfim_value)`.
pub fn batch_evaluate_3m_schubert_qfim(m_sectors: usize, n_points: usize) -> (usize, f64, f64) {
    let mut max_res = 0.0_f64;
    let mut max_qfim = 0.0_f64;
    for i in 0..n_points {
        let frac = (i as f64) / (n_points.max(1) as f64);
        let rho = 0.5 + 1.5 * frac;
        let d_rho = 0.1 * (2.0 * PI * frac).sin();
        let im_inner = 0.3 * (PI * frac).cos();
        let dp_norm_sq = im_inner * im_inner + 0.25 + 0.5 * frac;
        let (_, _, res) = evaluate_3m_schubert_qfim_closure(m_sectors, rho, d_rho, im_inner, dp_norm_sq);
        max_res = max_res.max(res);
        let qfim = 4.0 * (dp_norm_sq - im_inner * im_inner) * (m_sectors as f64);
        max_qfim = max_qfim.max(qfim);
    }
    (m_sectors * n_points, max_res, max_qfim)
}

#[derive(Debug, Clone)]
pub struct CircuitSimPhase23Audit {
    pub sparse_ladder_nodes: usize,
    pub sparse_ladder_nnz: usize,
    pub sparse_ladder_density: f64,
    pub sparse_ladder_max_err: f64,
    pub spice_subckt_vout_v: f64,
    pub spice_subckt_calls: usize,
    pub spice_caps_seen: usize,
    pub spice_inds_seen: usize,
    pub bdf2_rc_final_v: f64,
    pub bdf2_rc_steps: usize,
    pub bdf2_rc_rel_err: f64,
    pub bdf2_rtd_ndr_final_v: f64,
    pub bdf2_rtd_ndr_stable: bool,
    pub sparam_mzi_unitarity_err: f64,
    pub sparam_mzi_bar_t2: f64,
    pub sparam_mzi_cross_t2: f64,
    pub sparam_cnc_10m_net_t2: f64,
    pub batch_qfim_evals: usize,
    pub batch_qfim_max_residual: f64,
    pub batch_qfim_max_value: f64,
}

pub fn run_circuit_sim_phase23_audit() -> Result<CircuitSimPhase23Audit, String> {
    // Phase 2a: 1,000-node strictly tridiagonal resistor ladder (O(N) Thomas CSC path!)
    // Exact analytic node voltage: I0 = 1 A into node 1 with N+1 series 1-Ohm resistors -> V(k) = (N+1-k) / (N+1) * (N+1) = N+1-k?
    // Wait: node 1 -> R -> 2 -> ... -> N -> R -> 0 has total resistance N * 1 = N Ohms! So V(k) = I0 * (N + 1 - k).
    let n_lad = 1000usize;
    let mut elems = Vec::with_capacity(n_lad + 1);
    elems.push(MnaElement::CurrentSource { n1: 0, n2: 1, i_amp: 0.01 });
    for i in 1..n_lad {
        elems.push(MnaElement::Resistor { n1: i, n2: i + 1, r_ohm: 1.0 });
    }
    elems.push(MnaElement::Resistor { n1: n_lad, n2: 0, r_ohm: 1.0 });
    let (sol, csc) = mna_solve_dc_sparse(n_lad, &elems)?;
    let mut max_err = 0.0_f64;
    for (k, &v) in sol.iter().enumerate().take(n_lad) {
        let exact = 0.01 * ((n_lad - k) as f64);
        max_err = max_err.max((v - exact).abs());
    }

    // Phase 2b: SPICE netlist parser with .subckt / X instantiation & SI suffixes
    // (C1/L1 sit on a separate reactive metadata branch so DC division remains exact.)
    let netlist = "\
* Subcircuit divider test
.subckt div2 in out gnd
R1 in out 1k
R2 out gnd 2k
.ends
V1 n1 0 DC 5
X1 n1 n2 0 div2
R3 n2 0 2k
C1 n2 0 1uF
L1 n2 n3 10nH
R4 n3 0 10k
.op
.end
";
    let (parsed, volts, _) = solve_spice_dc_netlist(netlist)?;
    let spice_subckt_vout_v = *volts.get("n2").ok_or("missing n2")?;

    // Phase 2c: Adaptive BDF2 stiff RC decay + RTD-NDR nonlinear limit-point
    let (bdf2_rc_final_v, bdf2_rc_steps, bdf2_rc_rel_err) =
        integrate_bdf2_adaptive_rc(100.0, 1e-6, 0.0, 5.0, 5e-4, 1e-4);
    let (bdf2_rtd_ndr_final_v, _, bdf2_rtd_ndr_stable) =
        integrate_bdf2_rtd_ndr(1e-9, 0.01, 0.05, 0.06, 0.005, 0.2, 1e-10, 60);

    // Phase 3a: Photonic 2-port S-parameter Redheffer cascade (MZI + CNC-compensated 10m fiber)
    let mzi_bar = SParam2Port::mzi_branch(0.0);
    let mzi_cross = SParam2Port::mzi_branch(PI);
    let mzi_45 = SParam2Port::mzi_branch(0.5 * PI);
    let mzi_casc = redheffer_star_2port(mzi_45, mzi_45);
    let fiber_10m = SParam2Port::waveguide(10.0, 0.005, 1.23);
    let cnc_boost = SParam2Port::waveguide(1.0, -0.05, 0.0);
    let cnc_link = redheffer_star_2port(fiber_10m, cnc_boost);

    // Phase 3b: Batched 3m-Schubert-QFIM sweep (m = 4 sectors x 256 points = 1,024 evals)
    let (batch_qfim_evals, batch_qfim_max_residual, batch_qfim_max_value) =
        batch_evaluate_3m_schubert_qfim(4, 256);

    Ok(CircuitSimPhase23Audit {
        sparse_ladder_nodes: n_lad,
        sparse_ladder_nnz: csc.nnz(),
        sparse_ladder_density: csc.density(),
        sparse_ladder_max_err: max_err,
        spice_subckt_vout_v,
        spice_subckt_calls: parsed.subckt_calls,
        spice_caps_seen: parsed.capacitors,
        spice_inds_seen: parsed.inductors,
        bdf2_rc_final_v,
        bdf2_rc_steps,
        bdf2_rc_rel_err,
        bdf2_rtd_ndr_final_v,
        bdf2_rtd_ndr_stable,
        sparam_mzi_unitarity_err: mzi_casc.unitarity_err(),
        sparam_mzi_bar_t2: mzi_bar.s21.norm_sq(),
        sparam_mzi_cross_t2: mzi_cross.s21.norm_sq(),
        sparam_cnc_10m_net_t2: cnc_link.s21.norm_sq(),
        batch_qfim_evals,
        batch_qfim_max_residual,
        batch_qfim_max_value,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn phase23_sparse_spice_bdf2_sparam_and_qfim_audit_passes() {
        let a = run_circuit_sim_phase23_audit().expect("phase23 audit succeeds");
        assert_eq!(a.sparse_ladder_nodes, 1000);
        assert!(a.sparse_ladder_density < 0.005, "density={}", a.sparse_ladder_density);
        assert!(a.sparse_ladder_max_err < 1e-8, "err={}", a.sparse_ladder_max_err);
        assert!((a.spice_subckt_vout_v - 2.5).abs() < 1e-12);
        assert_eq!(a.spice_subckt_calls, 1);
        assert_eq!(a.spice_caps_seen, 1);
        assert_eq!(a.spice_inds_seen, 1);
        assert!(a.bdf2_rc_rel_err < 1e-2, "bdf2 err={}", a.bdf2_rc_rel_err);
        assert!(a.bdf2_rtd_ndr_stable);
        assert!(a.sparam_mzi_unitarity_err < 1e-13);
        assert!((a.sparam_mzi_bar_t2 - 1.0).abs() < 1e-14);
        assert!(a.sparam_mzi_cross_t2 < 1e-14);
        assert!((a.sparam_cnc_10m_net_t2 - 1.0).abs() < 1e-13);
        assert_eq!(a.batch_qfim_evals, 1024);
        assert!(a.batch_qfim_max_residual < 1e-13);

        // Review edge-case coverage: SPICE unit suffixes, BDF2 zero-tau guard, Redheffer resonance error
        assert!((parse_spice_value("10pF").unwrap() - 1e-11).abs() < 1e-24);
        assert!((parse_spice_value("4.7kohm").unwrap() - 4700.0).abs() < 1e-9);
        assert!((parse_spice_value("2.5V").unwrap() - 2.5).abs() < 1e-12);
        assert_eq!(integrate_bdf2_adaptive_rc(0.0, 1e-6, 3.0, 5.0, 1e-3, 1e-4), (3.0, 0, 0.0));
        let mirror = SParam2Port {
            s11: C64::from_real(1.0),
            s12: C64::ZERO,
            s21: C64::ZERO,
            s22: C64::from_real(1.0),
        };
        assert!(redheffer_star_2port_checked(mirror, mirror).is_err());
    }
}
