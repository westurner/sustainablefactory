//! Native numerical diagnostics for the Signals Pending boundary.
//!
//! This crate computes finite summaries and validates input metadata.

use std::fmt;

pub mod antimatter_gravity;
pub mod arc_dsl;
pub mod atsc;
pub mod bio;
pub mod cannon_mask_cad;
pub mod carbon_qc_tc;
pub mod finite_constraint_solvers;
pub mod dft_plabic_vrc;
pub mod dissipative_symplectic;
pub mod double_slit;
pub mod ebr_benchmark;
pub mod fusion_reactor_3d;
pub mod grassmannian_circuit_sim;
pub mod grassmannian_circuit_sim_ext;
pub mod grassmannian_nash;
pub mod layer_groups;
pub mod lhat;
pub mod madelung_lagrangian;
pub mod magnetics_and_metals;
pub mod mlgru_arch;
pub mod mlgru_host;
pub mod multi_array_imaging;
pub mod multi_reference_noci;
pub mod multipartite_entanglement;
pub mod nash_equilibrium;
pub mod navier_stokes;
pub mod nuclear_fusion;
pub mod option_pricing_game;
pub mod orbital_splat;
pub mod pareto_optimality;
pub mod penrose_zeldovich_q;
pub mod phase_retrieval;
pub mod photoelectric;
pub mod polariton_spp;
pub mod quantum_causal_inference;
pub mod quantum_gravity;
pub mod quantum_minimax;
pub mod quantum_trajectories;
pub mod riemann_spectral;
pub mod soliton_bus_arch;
pub mod sato_grassmannian;
pub mod sato_ns_yoshida;
pub mod slavnov_dpp;
pub mod stratton_chu_fdtd;
pub mod superradiance;
pub mod tangential_swirl;
pub mod tautochrone_bus_bench;
pub mod turner_model_18;
pub mod turner_model_19;
pub mod tautochrone_usdz_export;
pub mod tequila_simulator;
pub mod thermal_inelastic;
pub mod time_crystals;
pub mod wakefield_reactor;
pub mod welding_3d;
pub mod yang_mills_higgs_cpt;

#[cfg(feature = "python")]
use pyo3::exceptions::PyValueError;
#[cfg(feature = "python")]
use pyo3::prelude::*;
#[cfg(feature = "python")]
use pyo3::types::{PyDict, PyList};

#[cfg(feature = "python")]
#[pyfunction]
fn py_verify_layer_group<'py>(py: Python<'py>, number: u8) -> PyResult<Bound<'py, PyDict>> {
    let v = layer_groups::verify_layer_group(number)
        .ok_or_else(|| PyValueError::new_err(format!("layer group number must be 1..=80, got {number}")))?;
    let d = PyDict::new(py);
    d.set_item("number", v.number)?;
    d.set_item("symbol", v.symbol)?;
    d.set_item("crystal_system", v.crystal_system)?;
    d.set_item("wallpaper_projection", v.wallpaper_projection)?;
    d.set_item("expected_order", v.expected_order)?;
    d.set_item("actual_order", v.actual_order)?;
    d.set_item("wallpaper_order", v.wallpaper_order)?;
    d.set_item("has_identity", v.has_identity)?;
    d.set_item("closed_under_composition", v.closed_under_composition)?;
    d.set_item("all_have_inverses", v.all_have_inverses)?;
    d.set_item("order_matches", v.order_matches)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_verify_all_80_layer_groups<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyList>> {
    let list = PyList::empty(py);
    for num in 1u8..=80 {
        list.append(py_verify_layer_group(py, num)?)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_layer_group_orbit(number: u8, u: f64, v: f64, z: f64) -> PyResult<Vec<(f64, f64, f64)>> {
    layer_groups::layer_group_orbit(number, u, v, z)
        .ok_or_else(|| PyValueError::new_err(format!("layer group number must be 1..=80, got {number}")))
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_evaluate_gram_dpp<'py>(
    py: Python<'py>,
    features: Vec<Vec<f64>>,
    eps: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let ev = slavnov_dpp::evaluate_gram_dpp(&features, eps)
        .map_err(|e| PyValueError::new_err(format!("DPP error: {e:?}")))?;
    let d = PyDict::new(py);
    d.set_item("gram", ev.gram)?;
    d.set_item("log_det", ev.log_det)?;
    d.set_item("inverse", ev.inverse)?;
    d.set_item("grad_features", ev.grad_features)?;
    d.set_item("cholesky_diag_ratio_sq", ev.cholesky_diag_ratio_sq)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_nqueens_oracle_dpp_coverage<'py>(
    py: Python<'py>,
    size: usize,
    select_k: usize,
    eps: f64,
    orbifold_quotient: bool,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = if orbifold_quotient {
        slavnov_dpp::nqueens_orbifold_dpp_coverage(size, select_k, eps)
    } else {
        slavnov_dpp::nqueens_oracle_dpp_coverage(size, select_k, eps)
    }
    .map_err(|e| PyValueError::new_err(format!("DPP error: {e:?}")))?;
    let d = PyDict::new(py);
    d.set_item("problem", rep.problem)?;
    d.set_item("total_exact_solutions", rep.total_exact_solutions)?;
    d.set_item("requested_k", rep.requested_k)?;
    d.set_item("selected_distinct_solutions", rep.selected_distinct_solutions)?;
    d.set_item("selected_distinct_d4_orbits", rep.selected_distinct_d4_orbits)?;
    d.set_item("final_log_det", rep.final_log_det)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_solve_noci_generalized<'py>(
    py: Python<'py>,
    hamiltonian: Vec<Vec<f64>>,
    overlap: Vec<Vec<f64>>,
    overlap_cutoff: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let sol = multi_reference_noci::solve_noci_generalized(&hamiltonian, &overlap, overlap_cutoff)
        .map_err(|e| PyValueError::new_err(format!("NOCI error: {e:?}")))?;
    let d = PyDict::new(py);
    d.set_item("eigenvalues", sol.eigenvalues)?;
    d.set_item("eigenvectors", sol.eigenvectors)?;
    d.set_item("overlap_eigenvalues", sol.overlap_eigenvalues)?;
    d.set_item("retained_rank", sol.retained_rank)?;
    d.set_item("overlap_condition_number", sol.overlap_condition_number)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_benchmark_stretched_h2_noci<'py>(
    py: Python<'py>,
    hopping_t: f64,
    onsite_u: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let b = multi_reference_noci::benchmark_stretched_h2_noci(hopping_t, onsite_u)
        .map_err(|e| PyValueError::new_err(format!("NOCI benchmark error: {e:?}")))?;
    let d = PyDict::new(py);
    d.set_item("hopping_t", b.hopping_t)?;
    d.set_item("onsite_u", b.onsite_u)?;
    d.set_item("rhf_energy", b.rhf_energy)?;
    d.set_item("uhf_energy", b.uhf_energy)?;
    d.set_item("uhf_s_squared", b.uhf_s_squared)?;
    d.set_item("noci_2state_energy", b.noci_2state_energy)?;
    d.set_item("noci_2state_s_squared", b.noci_2state_s_squared)?;
    d.set_item("noci_3state_energy", b.noci_3state_energy)?;
    d.set_item("noci_3state_s_squared", b.noci_3state_s_squared)?;
    d.set_item("fci_ground_energy", b.fci_ground_energy)?;
    d.set_item("noci_3state_minus_fci_error", b.noci_3state_minus_fci_error)?;
    d.set_item("tequila_pauli_noci_energy", b.tequila_pauli_noci_energy)?;
    d.set_item("overlap_s01", b.overlap_s01)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (size, trajectories=12, max_steps=120, step_size=0.15, grad_tol=1e-4, dpp_weight=0.02, seed=42))]
fn py_run_ebr_nqueens_benchmark<'py>(
    py: Python<'py>,
    size: usize,
    trajectories: usize,
    max_steps: usize,
    step_size: f64,
    grad_tol: f64,
    dpp_weight: f64,
    seed: u64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = ebr_benchmark::run_ebr_nqueens_benchmark(
        size,
        trajectories,
        max_steps,
        step_size,
        grad_tol,
        dpp_weight,
        seed,
    );
    let d = PyDict::new(py);
    d.set_item("problem", r.problem)?;
    d.set_item("seed", r.seed)?;
    d.set_item("trajectories", r.trajectories)?;
    d.set_item("max_steps", r.max_steps)?;
    d.set_item("dpp_weight", r.dpp_weight)?;
    d.set_item("valid_trajectories", r.valid_trajectories)?;
    d.set_item("pass_at_1", r.pass_at_1)?;
    d.set_item("distinct_valid_solutions", r.distinct_valid_solutions)?;
    d.set_item("distinct_d4_orbits", r.distinct_d4_orbits)?;
    d.set_item("exact_oracle_solutions", r.exact_oracle_solutions)?;
    d.set_item("mean_halting_steps", r.mean_halting_steps)?;
    d.set_item("wall_time_ms", r.wall_time_ms)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_extract_grid_objects<'py>(
    py: Python<'py>,
    grid: Vec<Vec<u8>>,
) -> PyResult<Bound<'py, PyList>> {
    let objs = arc_dsl::extract_objects(&grid);
    let list = PyList::empty(py);
    for o in objs {
        let d = PyDict::new(py);
        d.set_item("color", o.color)?;
        d.set_item("area", o.area())?;
        d.set_item("min_row", o.min_row)?;
        d.set_item("max_row", o.max_row)?;
        d.set_item("min_col", o.min_col)?;
        d.set_item("max_col", o.max_col)?;
        d.set_item("aspect_ratio", o.aspect_ratio)?;
        d.set_item("bbox_fill_density", o.bbox_fill_density)?;
        d.set_item("cov_det_2d", o.cov_det_2d)?;
        d.set_item("principal_angle_rad", o.principal_angle_rad)?;
        list.append(d)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_apply_d4_grid_op_tequila(grid: Vec<Vec<u8>>, op_name: &str) -> PyResult<Vec<Vec<u16>>> {
    let op = match op_name {
        "rotate90" => arc_dsl::GridOp::Rotate90,
        "rotate180" => arc_dsl::GridOp::Rotate180,
        "rotate270" => arc_dsl::GridOp::Rotate270,
        "flip_horizontal" => arc_dsl::GridOp::FlipHorizontal,
        "flip_vertical" => arc_dsl::GridOp::FlipVertical,
        "transpose" => arc_dsl::GridOp::Transpose,
        other => {
            return Err(PyValueError::new_err(format!(
                "unsupported D4 op_name: {other}"
            )))
        }
    };
    let out = arc_dsl::apply_grid_op_via_tequila_circuit(&grid, &op).ok_or_else(|| {
        PyValueError::new_err("grid must be a non-empty square power-of-two (2^m x 2^m) grid")
    })?;
    Ok(out
        .into_iter()
        .map(|row| row.into_iter().map(u16::from).collect())
        .collect())
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_synthesize_grid_program(
    train_pairs: Vec<(Vec<Vec<u8>>, Vec<Vec<u8>>)>,
    test_input: Vec<Vec<u8>>,
    max_depth: usize,
) -> PyResult<(Vec<String>, Vec<Vec<u16>>)> {
    let prog = arc_dsl::synthesize_grid_program(&train_pairs, max_depth)
        .ok_or_else(|| PyValueError::new_err("no compositional program found within max_depth"))?;
    let op_names: Vec<String> = prog.ops.iter().map(|op| format!("{op:?}")).collect();
    let test_out = arc_dsl::apply_program(&test_input, &prog)
        .into_iter()
        .map(|row| row.into_iter().map(u16::from).collect())
        .collect();
    Ok((op_names, test_out))
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_find_first_n_riemann_zeros<'py>(
    py: Python<'py>,
    count: usize,
) -> PyResult<Bound<'py, PyList>> {
    let zeros = riemann_spectral::find_first_n_riemann_zeros(count);
    let list = PyList::empty(py);
    for z in zeros {
        let d = PyDict::new(py);
        d.set_item("index", z.index)?;
        d.set_item("gamma", z.gamma)?;
        d.set_item("hardy_z_exact", z.hardy_z_exact)?;
        d.set_item("hardy_z_riemann_siegel_c2", z.hardy_z_riemann_siegel_c2)?;
        d.set_item("hardy_z_riemann_siegel_c4", z.hardy_z_riemann_siegel_c4)?;
        d.set_item("zeta_abs", z.zeta_abs)?;
        d.set_item("borwein_zeta_abs", z.borwein_zeta_abs)?;
        d.set_item("z_prime", z.z_prime)?;
        d.set_item("jensen_polya_j", z.jensen_polya_j)?;
        list.append(d)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_madelung_bohm_jensen_polya<'py>(
    py: Python<'py>,
    gamma: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = riemann_spectral::evaluate_madelung_bohm_jensen_polya(gamma);
    let d = PyDict::new(py);
    d.set_item("gamma", a.gamma)?;
    d.set_item("z0", a.z0)?;
    d.set_item("z_prime", a.z_prime)?;
    d.set_item("z_double_prime", a.z_double_prime)?;
    d.set_item("j_osmotic", a.j_osmotic)?;
    d.set_item("j_bohm", a.j_bohm)?;
    d.set_item("j_total", a.j_total)?;
    d.set_item("bohm_ratio", a.bohm_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_gram_law_and_lehmer<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let grams = riemann_spectral::audit_gram_law_window();
    let gram_list = PyList::empty(py);
    for g in grams {
        let gd = PyDict::new(py);
        gd.set_item("gram_index", g.gram_index)?;
        gd.set_item("gram_holds", g.gram_holds)?;
        gd.set_item("gamma", g.point.gamma)?;
        gd.set_item("z0", g.point.z0)?;
        gd.set_item("z_prime", g.point.z_prime)?;
        gd.set_item("z_double_prime", g.point.z_double_prime)?;
        gd.set_item("j_osmotic", g.point.j_osmotic)?;
        gd.set_item("j_bohm", g.point.j_bohm)?;
        gd.set_item("j_total", g.point.j_total)?;
        gd.set_item("bohm_ratio", g.point.bohm_ratio)?;
        gram_list.append(gd)?;
    }
    let lehmer = riemann_spectral::audit_lehmer_1956_pair();
    let ld = PyDict::new(py);
    ld.set_item("gamma_left", lehmer.gamma_left)?;
    ld.set_item("gamma_right", lehmer.gamma_right)?;
    ld.set_item("gap", lehmer.gap)?;
    ld.set_item("extremum_gamma", lehmer.extremum.gamma)?;
    ld.set_item("z0", lehmer.extremum.z0)?;
    ld.set_item("z_prime", lehmer.extremum.z_prime)?;
    ld.set_item("z_double_prime", lehmer.extremum.z_double_prime)?;
    ld.set_item("j_osmotic", lehmer.extremum.j_osmotic)?;
    ld.set_item("j_bohm", lehmer.extremum.j_bohm)?;
    ld.set_item("j_total", lehmer.extremum.j_total)?;
    ld.set_item("bohm_ratio", lehmer.extremum.bohm_ratio)?;

    let out = PyDict::new(py);
    out.set_item("gram_window", gram_list)?;
    out.set_item("lehmer_1956", ld)?;
    Ok(out)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_compare_rs_c2_vs_c4<'py>(py: Python<'py>, t: f64) -> PyResult<Bound<'py, PyDict>> {
    let c2 = riemann_spectral::hardy_z_riemann_siegel(t);
    let c4_jet = riemann_spectral::hardy_z_riemann_siegel_c4_jet(t);
    let d = PyDict::new(py);
    d.set_item("t", t)?;
    d.set_item("z_rs_c2", c2)?;
    d.set_item("z_rs_c4", c4_jet.v)?;
    d.set_item("z_prime_rs_c4", c4_jet.d1)?;
    d.set_item("z_double_prime_rs_c4", c4_jet.d2)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_regular_graphs_bass_ihara<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyList>> {
    let graphs = [
        riemann_spectral::k33_graph_6(),
        riemann_spectral::petersen_graph_10(),
        riemann_spectral::heawood_graph_14(),
        riemann_spectral::mobius_kantor_graph_16(),
        riemann_spectral::barbell_non_ramanujan_14(),
    ];
    let list = PyList::empty(py);
    for (name, deg, adj) in &graphs {
        let rep = riemann_spectral::analyze_regular_graph_bass_ihara(name, *deg, adj);
        let d = PyDict::new(py);
        d.set_item("name", rep.name)?;
        d.set_item("vertices", rep.vertices)?;
        d.set_item("degree", rep.degree)?;
        d.set_item("q", rep.q)?;
        d.set_item("is_regular", rep.is_regular)?;
        d.set_item("is_connected", rep.is_connected)?;
        d.set_item("ramanujan_bound", rep.ramanujan_bound)?;
        d.set_item("eigenvalues", rep.eigenvalues)?;
        d.set_item(
            "max_nontrivial_abs_eigenvalue",
            rep.max_nontrivial_abs_eigenvalue,
        )?;
        d.set_item("markov_spectral_gap", rep.markov_spectral_gap)?;
        d.set_item("ramanujan_margin", rep.ramanujan_margin)?;
        d.set_item("is_ramanujan", rep.is_ramanujan)?;
        d.set_item("nontrivial_off_circle_count", rep.nontrivial_off_circle_count)?;
        let roots_list = PyList::empty(py);
        for r in rep.roots {
            let rd = PyDict::new(py);
            rd.set_item("eigenvalue", r.eigenvalue)?;
            rd.set_item("u_re", r.u_re)?;
            rd.set_item("u_im", r.u_im)?;
            rd.set_item("modulus_sq", r.modulus_sq)?;
            rd.set_item("is_trivial", r.is_trivial)?;
            rd.set_item("on_critical_circle", r.on_critical_circle)?;
            roots_list.append(rd)?;
        }
        d.set_item("roots", roots_list)?;
        list.append(d)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (critical_gammas, max_n, off_line_sigma_dev=None, off_line_gamma=None))]
fn py_li_partial_coefficients(
    critical_gammas: Vec<f64>,
    max_n: usize,
    off_line_sigma_dev: Option<f64>,
    off_line_gamma: Option<f64>,
) -> Vec<f64> {
    let quartet = match (off_line_sigma_dev, off_line_gamma) {
        (Some(s), Some(g)) => Some((s, g)),
        _ => None,
    };
    riemann_spectral::li_partial_coefficients(&critical_gammas, max_n, quartet)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_celestial_holography_and_turner_graviton<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = riemann_spectral::audit_celestial_holography_and_turner_graviton();
    let d = PyDict::new(py);
    d.set_item("plancherel_bose_max_diff", rep.plancherel_bose_max_diff)?;
    d.set_item("m1_quadrature", rep.m1_quadrature)?;
    d.set_item("m1_exact", rep.m1_exact)?;
    d.set_item("m1_abs_error", rep.m1_abs_error)?;
    d.set_item("m2_quadrature", rep.m2_quadrature)?;
    d.set_item("m2_exact", rep.m2_exact)?;
    d.set_item("m2_abs_error", rep.m2_abs_error)?;
    d.set_item("m3_quadrature", rep.m3_quadrature)?;
    d.set_item("m3_reference", rep.m3_reference)?;
    d.set_item("m3_abs_error", rep.m3_abs_error)?;
    d.set_item("m3_upper_bound", rep.m3_upper_bound)?;
    d.set_item("m3_even_part", rep.m3_even_part)?;
    d.set_item("m3_odd_excess", rep.m3_odd_excess)?;
    d.set_item(
        "plancherel_two_loop_deficit_coeff",
        rep.plancherel_two_loop_deficit_coeff,
    )?;
    d.set_item(
        "googly_principal_series_rel_err",
        rep.googly_principal_series_rel_err,
    )?;
    d.set_item(
        "googly_off_line_symmetry_breaking",
        rep.googly_off_line_symmetry_breaking,
    )?;
    d.set_item("gr24_f2_points", rep.gr24_f2_points)?;
    d.set_item("gr24_f3_points", rep.gr24_f3_points)?;
    d.set_item("gr24_f5_points", rep.gr24_f5_points)?;
    d.set_item("gr24_f7_points", rep.gr24_f7_points)?;
    d.set_item("gr24_rref_matches_polynomial", rep.gr24_rref_matches_polynomial)?;
    d.set_item("cesaro_at_half", rep.cesaro_at_half)?;
    d.set_item("cesaro_at_quarter", rep.cesaro_at_quarter)?;
    d.set_item("cesaro_at_three_quarters", rep.cesaro_at_three_quarters)?;
    d.set_item("cesaro_even_symmetry_diff", rep.cesaro_even_symmetry_diff)?;
    d.set_item(
        "turner_model15_mercury_arcsec_century",
        rep.turner_model15_mercury_arcsec_century,
    )?;
    d.set_item("turner_model15_rel_err_vs_gr", rep.turner_model15_rel_err_vs_gr)?;
    d.set_item(
        "turner_model15_solar_light_bending_arcsec",
        rep.turner_model15_solar_light_bending_arcsec,
    )?;
    d.set_item(
        "turner_model15_cayley_shadow_norm_at_half",
        rep.turner_model15_cayley_shadow_norm_at_half,
    )?;
    d.set_item(
        "turner_model15_cayley_shadow_norm_at_one",
        rep.turner_model15_cayley_shadow_norm_at_one,
    )?;
    d.set_item(
        "turner_model15a_active_laser_deflection",
        rep.turner_model15a_active_laser_deflection,
    )?;
    d.set_item(
        "turner_model15b_active_laser_deflection",
        rep.turner_model15b_active_laser_deflection,
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_ba_lax_pair<'py>(
    py: Python<'py>,
    k: f64,
    z_re: f64,
    z_im: f64,
    x: f64,
    y: f64,
    t: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_ba_lax_pair(k, z_re, z_im, x, y, t);
    let d = PyDict::new(py);
    d.set_item("u", a.u)?;
    d.set_item("psi_re", a.psi_re)?;
    d.set_item("psi_im", a.psi_im)?;
    d.set_item("b2_residual_abs", a.b2_residual_abs)?;
    d.set_item("b3_residual_abs", a.b3_residual_abs)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_akns_solitons<'py>(
    py: Python<'py>,
    amp: f64,
    x: f64,
    t: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_akns_solitons(amp, x, t);
    let d = PyDict::new(py);
    d.set_item("bright_abs", a.bright_abs)?;
    d.set_item("bright_nls_residual_abs", a.bright_nls_residual_abs)?;
    d.set_item("dark_abs", a.dark_abs)?;
    d.set_item("dark_gpe_residual_abs", a.dark_gpe_residual_abs)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_dual_schubert_qfim<'py>(
    py: Python<'py>,
    rho_fwd: [f64; 6],
    drho_fwd: [f64; 6],
    dphi_fwd: [f64; 6],
    rho_dual: [f64; 6],
    drho_dual: [f64; 6],
    dphi_dual: [f64; 6],
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_dual_schubert_qfim(
        rho_fwd, drho_fwd, dphi_fwd, rho_dual, drho_dual, dphi_dual,
    );
    let d = PyDict::new(py);
    d.set_item("fq_forward", a.fq_forward)?;
    d.set_item("bohm_forward", a.bohm_forward)?;
    d.set_item("phase_forward", a.phase_forward)?;
    d.set_item("geometric_forward", a.geometric_forward)?;
    d.set_item("forward_identity_residual", a.forward_identity_residual)?;
    d.set_item("fq_dual", a.fq_dual)?;
    d.set_item("bohm_dual", a.bohm_dual)?;
    d.set_item("phase_dual", a.phase_dual)?;
    d.set_item("geometric_dual", a.geometric_dual)?;
    d.set_item("fq_total_six_channel", a.fq_total_six_channel)?;
    d.set_item("total_identity_residual", a.total_identity_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_sharoglazova_klaers_evanescent_qfim<'py>(
    py: Python<'py>,
    hbar: f64,
    mass: f64,
    e_abs: f64,
    j0: f64,
    x: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_sharoglazova_klaers_evanescent_qfim(hbar, mass, e_abs, j0, x)
        .map_err(pyo3::exceptions::PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("kappa_bar", a.kappa_bar)?;
    d.set_item("delta_kappa", a.delta_kappa)?;
    d.set_item("fubini_study_xx", a.fubini_study_xx)?;
    d.set_item("qfim_xx", a.qfim_xx)?;
    d.set_item("ch1_bohm_speed_sq", a.ch1_bohm_speed_sq)?;
    d.set_item("ch2_osmotic_speed_sq", a.ch2_osmotic_speed_sq)?;
    d.set_item("ch3_qfim_speed_sq", a.ch3_qfim_speed_sq)?;
    d.set_item("total_v_eff_sq", a.total_v_eff_sq)?;
    d.set_item("theoretical_v_eff_sq", a.theoretical_v_eff_sq)?;
    d.set_item("speed_law_residual", a.speed_law_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_carleman_euler_products<'py>(
    py: Python<'py>,
    sigma: f64,
    t: f64,
    prime_limit: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_carleman_euler_products(sigma, t, prime_limit);
    let d = PyDict::new(py);
    d.set_item("prime_count", a.prime_count)?;
    d.set_item("det1_abs", a.det1_abs)?;
    d.set_item("det2_abs", a.det2_abs)?;
    d.set_item("det3_abs", a.det3_abs)?;
    d.set_item("det3_re", a.det3_re)?;
    d.set_item("det3_im", a.det3_im)?;
    d.set_item("sum_p_neg_2sigma", a.sum_p_neg_2sigma)?;
    d.set_item("sum_p_neg_3sigma", a.sum_p_neg_3sigma)?;
    d.set_item(
        "det2_multiplicative_anomaly_residual",
        a.det2_multiplicative_anomaly_residual,
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_weil_gaussian_quad_form<'py>(
    py: Python<'py>,
    zeros: Vec<(f64, f64, u32)>,
    coeffs: Vec<f64>,
    shifts: Vec<f64>,
    off_line_gamma: f64,
    off_line_eta: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_weil_gaussian_quad_form(
        &zeros,
        &coeffs,
        &shifts,
        off_line_gamma,
        off_line_eta,
    );
    let d = PyDict::new(py);
    d.set_item("quad_form_re", a.quad_form_re)?;
    d.set_item("quad_form_im", a.quad_form_im)?;
    d.set_item("off_line_witness_value", a.off_line_witness_value)?;
    d.set_item("theoretical_neg_4pi_bound", a.theoretical_neg_4pi_bound)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_segal_wilson_gr24_tau<'py>(
    py: Python<'py>,
    v: [f64; 4],
    w: [f64; 4],
    t1: f64,
    t2: f64,
    t3: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_segal_wilson_gr24_tau(v, w, t1, t2, t3)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("det_fredholm_re", a.det_fredholm_re)?;
    d.set_item("det_fredholm_im", a.det_fredholm_im)?;
    d.set_item("tau_u_over_p23_re", a.tau_u_over_p23_re)?;
    d.set_item("tau_u_over_p23_im", a.tau_u_over_p23_im)?;
    d.set_item("mismatch_abs", a.mismatch_abs)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_riemann_spectral_bridge<'py>(
    py: Python<'py>,
    sigma_dev: f64,
    gamma: f64,
    z0: f64,
    t: f64,
    dz: f64,
    a0: f64,
    a1: f64,
    a2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_riemann_spectral_bridge(
        sigma_dev, gamma, z0, t, dz, a0, a1, a2,
    );
    let d = PyDict::new(py);
    d.set_item("li_modulus_sq", a.li_modulus_sq)?;
    d.set_item("cayley_norm_sq", a.cayley_norm_sq)?;
    d.set_item("li_cayley_mismatch", a.li_cayley_mismatch)?;
    d.set_item("dbn_quad_heat", a.dbn_quad_heat)?;
    d.set_item("neg_local_double_zero_re", a.neg_local_double_zero_re)?;
    d.set_item("dbn_mismatch", a.dbn_mismatch)?;
    d.set_item("jensen_turan", a.jensen_turan)?;
    d.set_item("madelung_osmotic_plus_bohm", a.madelung_osmotic_plus_bohm)?;
    d.set_item("jensen_mismatch", a.jensen_mismatch)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_carleman_det3_anomaly<'py>(
    py: Python<'py>,
    sigma: f64,
    t: f64,
    prime_limit: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_carleman_det3_anomaly(sigma, t, prime_limit);
    let d = PyDict::new(py);
    d.set_item("prime_count", a.prime_count)?;
    d.set_item("det1_mul_residual", a.det1_mul_residual)?;
    d.set_item("det3_anomaly_residual", a.det3_anomaly_residual)?;
    d.set_item("det3_a_abs", a.det3_a_abs)?;
    d.set_item("det3_b_abs", a.det3_b_abs)?;
    d.set_item("det3_ab_abs", a.det3_ab_abs)?;
    d.set_item("anomaly_exp_abs", a.anomaly_exp_abs)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_weil_infinite_tail<'py>(
    py: Python<'py>,
    gammas: Vec<f64>,
    off_line_gamma: f64,
    off_line_eta: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = sato_grassmannian::evaluate_weil_infinite_tail_audit(
        &gammas,
        off_line_gamma,
        off_line_eta,
    );
    let d = PyDict::new(py);
    d.set_item("core_witness_re", a.core_witness_re)?;
    d.set_item("tail_abs_sum", a.tail_abs_sum)?;
    d.set_item("tail_re_sum", a.tail_re_sum)?;
    d.set_item("full_sum_re", a.full_sum_re)?;
    d.set_item("theoretical_neg_4pi_bound", a.theoretical_neg_4pi_bound)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_finite_dim_fredholm_det<'py>(
    py: Python<'py>,
    a: f64,
    b: f64,
    c: f64,
    d_val: f64,
    shear: f64,
    rot_theta: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = sato_grassmannian::evaluate_finite_dim_fredholm_det(a, b, c, d_val, shear, rot_theta);
    let d = PyDict::new(py);
    d.set_item("nilpotent_shear_det_re", r.nilpotent_shear_det_re)?;
    d.set_item("nilpotent_shear_err", r.nilpotent_shear_err)?;
    d.set_item("block_lower_det_re", r.block_lower_det_re)?;
    d.set_item("expected_ad_minus_bc", r.expected_ad_minus_bc)?;
    d.set_item("block_lower_err", r.block_lower_err)?;
    d.set_item("conj_invariance_err", r.conj_invariance_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_finite_rank_invariant_det<'py>(
    py: Python<'py>,
    v: [f64; 4],
    w: [f64; 4],
    t1: f64,
    t2: f64,
    t3: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = sato_grassmannian::evaluate_finite_rank_invariant_det(v, w, t1, t2, t3)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("ambient_dim", r.ambient_dim)?;
    d.set_item("invariant_dim", r.invariant_dim)?;
    d.set_item("invariance_residual", r.invariance_residual)?;
    d.set_item("orth_ker_residual", r.orth_ker_residual)?;
    d.set_item("det_v_re", r.det_v_re)?;
    d.set_item("det_w_re", r.det_w_re)?;
    d.set_item("tau_over_p23_re", r.tau_over_p23_re)?;
    d.set_item("subspace_indep_err", r.subspace_indep_err)?;
    d.set_item("det_vs_tau_err", r.det_vs_tau_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_strip_gaussian_combo_decay<'py>(
    py: Python<'py>,
    gammas: Vec<f64>,
    coeffs: Vec<f64>,
    delta: f64,
    strip_b: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = sato_grassmannian::evaluate_strip_gaussian_combo_decay(
        &gammas, &coeffs, delta, strip_b,
    );
    let d = PyDict::new(py);
    d.set_item("strip_constant", r.strip_constant)?;
    d.set_item("max_bound_ratio", r.max_bound_ratio)?;
    d.set_item("subgaussian_density_sum", r.subgaussian_density_sum)?;
    d.set_item("weil_strip_re", r.weil_strip_re)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_trace_class_lipschitz<'py>(
    py: Python<'py>,
    beta: f64,
    n_low: usize,
    n_high: usize,
) -> PyResult<Bound<'py, PyDict>> {
    if !(beta > 0.0 && n_low < n_high) {
        return Err(PyValueError::new_err(
            "require beta > 0.0 and n_low < n_high",
        ));
    }
    let (det_high, lhs_diff, rhs_simon_bound, bound_ratio) =
        sato_grassmannian::evaluate_trace_class_lipschitz_audit(beta, n_low, n_high);
    let d = PyDict::new(py);
    d.set_item("det_high", det_high)?;
    d.set_item("lhs_diff", lhs_diff)?;
    d.set_item("rhs_simon_bound", rhs_simon_bound)?;
    d.set_item("bound_ratio", bound_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_connes_prolate_even_ground_pair<'py>(
    py: Python<'py>,
    lambda: f64,
    n_even: usize,
) -> PyResult<Bound<'py, PyDict>> {
    if !(lambda > 0.0 && n_even >= 2) {
        return Err(PyValueError::new_err(
            "require lambda > 0.0 and n_even >= 2",
        ));
    }
    let (c_param, e0_prolate, e1_prolate, ho_ground_approx) =
        sato_grassmannian::evaluate_connes_prolate_even_ground_pair(lambda, n_even);
    let d = PyDict::new(py);
    d.set_item("c_param", c_param)?;
    d.set_item("e0_prolate", e0_prolate)?;
    d.set_item("e1_prolate", e1_prolate)?;
    d.set_item("ho_ground_approx", ho_ground_approx)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_adelic_det3_counterterm<'py>(
    py: Python<'py>,
    sigma: f64,
    t: f64,
    x_max: usize,
) -> PyResult<Bound<'py, PyDict>> {
    if x_max < 2 {
        return Err(PyValueError::new_err("require x_max >= 2"));
    }
    let (n_primes, euler_norm, det3_norm, counterterm_re, recon_err) =
        sato_grassmannian::evaluate_adelic_det3_counterterm_audit(sigma, t, x_max);
    let d = PyDict::new(py);
    d.set_item("n_primes", n_primes)?;
    d.set_item("euler_norm", euler_norm)?;
    d.set_item("det3_norm", det3_norm)?;
    d.set_item("counterterm_re", counterterm_re)?;
    d.set_item("recon_err", recon_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_gln_li_and_prolate_lambda_tower<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (
        min_critical_li_re,
        offline_cayley_norm,
        prolate_ho_err_lam15,
        prolate_ho_err_lam30,
        max_det3_recon_err,
    ) = sato_grassmannian::evaluate_gln_li_and_prolate_lambda_tower_audit();
    let d = PyDict::new(py);
    d.set_item("min_critical_li_re", min_critical_li_re)?;
    d.set_item("offline_cayley_norm", offline_cayley_norm)?;
    d.set_item("prolate_ho_err_lam15", prolate_ho_err_lam15)?;
    d.set_item("prolate_ho_err_lam30", prolate_ho_err_lam30)?;
    d.set_item("max_det3_recon_err", max_det3_recon_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_schubert_chart_transition_vortex<'py>(
    py: Python<'py>,
    eps: f64,
    x: f64,
    y: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_schubert_chart_transition_vortex(eps, x, y);
    let d = PyDict::new(py);
    d.set_item("p01_abs", a.p01_abs)?;
    d.set_item("p02_abs", a.p02_abs)?;
    d.set_item("klein_quadric_residual", a.klein_quadric_residual)?;
    d.set_item("cancellation_residual", a.cancellation_residual)?;
    d.set_item("omega02_u01_abs", a.omega02_u01_abs)?;
    d.set_item("omega02_u13_identity_residual", a.omega02_u13_identity_residual)?;
    d.set_item("qfim_regularized_at_node", a.qfim_regularized_at_node)?;
    d.set_item("chart_switched_to_omega02", a.chart_switched_to_omega02)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_bateman_vs_chat_heff<'py>(
    py: Python<'py>,
    e_val: f64,
    hbar: f64,
    nu: f64,
    k: f64,
    psi_re: f64,
    psi_im: f64,
    psit_re: f64,
    psit_im: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_bateman_vs_chat_heff(
        e_val, hbar, nu, k, psi_re, psi_im, psit_re, psit_im,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("chat_hermiticity_residual", a.chat_hermiticity_residual)?;
    d.set_item("chat_total_norm_rate", a.chat_total_norm_rate)?;
    d.set_item("bateman_primal_norm_rate", a.bateman_primal_norm_rate)?;
    d.set_item("bateman_expected_primal_rate", a.bateman_expected_primal_rate)?;
    d.set_item("bateman_dual_norm_rate", a.bateman_dual_norm_rate)?;
    d.set_item("bateman_pairing_rate_abs", a.bateman_pairing_rate_abs)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_clebsch_spinor_vorticity<'py>(
    py: Python<'py>,
    hbar: f64,
    mass: f64,
    theta: f64,
    dtheta_x: f64,
    dtheta_y: f64,
    dphi1_x: f64,
    dphi1_y: f64,
    dphi2_x: f64,
    dphi2_y: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_clebsch_spinor_vorticity(
        hbar, mass, theta, dtheta_x, dtheta_y, dphi1_x, dphi1_y, dphi2_x, dphi2_y,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("unit_norm_residual", a.unit_norm_residual)?;
    d.set_item("berry_velocity_x", a.berry_velocity_x)?;
    d.set_item("berry_velocity_y", a.berry_velocity_y)?;
    d.set_item("qfim_xx", a.qfim_xx)?;
    d.set_item("fubini_study_xx", a.fubini_study_xx)?;
    d.set_item("qfim_identity_residual", a.qfim_identity_residual)?;
    d.set_item("vorticity_z", a.vorticity_z)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_taylor_green_2d<'py>(
    py: Python<'py>,
    rho0: f64,
    u0: f64,
    nu: f64,
    k: f64,
    x: f64,
    y: f64,
    t: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_taylor_green_2d(rho0, u0, nu, k, x, y, t)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("u", a.u)?;
    d.set_item("v", a.v)?;
    d.set_item("pressure", a.pressure)?;
    d.set_item("vorticity", a.vorticity)?;
    d.set_item("div_residual", a.div_residual)?;
    d.set_item("mom_x_residual", a.mom_x_residual)?;
    d.set_item("mom_y_residual", a.mom_y_residual)?;
    d.set_item("energy", a.energy)?;
    d.set_item("enstrophy", a.enstrophy)?;
    d.set_item("energy_enstrophy_decay_residual", a.energy_enstrophy_decay_residual)?;
    d.set_item("ch2_osmotic_energy", a.ch2_osmotic_energy)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_lamb_oseen_2d<'py>(
    py: Python<'py>,
    gamma: f64,
    nu: f64,
    x: f64,
    y: f64,
    t: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_lamb_oseen_2d(gamma, nu, x, y, t)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("vorticity", a.vorticity)?;
    d.set_item("peak_core_vorticity", a.peak_core_vorticity)?;
    d.set_item("heat_pde_residual", a.heat_pde_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_beltrami_abc_3d<'py>(
    py: Python<'py>,
    rho0: f64,
    a_amp: f64,
    b_amp: f64,
    c_amp: f64,
    nu: f64,
    k: f64,
    x: f64,
    y: f64,
    z: f64,
    t: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_beltrami_abc_3d(rho0, a_amp, b_amp, c_amp, nu, k, x, y, z, t)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("eigen_curl_residual", a.eigen_curl_residual)?;
    d.set_item("laplacian_residual", a.laplacian_residual)?;
    d.set_item("momentum_max_residual", a.momentum_max_residual)?;
    d.set_item("helicity", a.helicity)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_viscous_burgers_cole_hopf<'py>(
    py: Python<'py>,
    c: f64,
    a_amp: f64,
    nu: f64,
    x: f64,
    t: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_viscous_burgers_cole_hopf(c, a_amp, nu, x, t)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("velocity", a.velocity)?;
    d.set_item("burgers_pde_residual", a.burgers_pde_residual)?;
    d.set_item("cole_hopf_tau_heat_residual", a.cole_hopf_tau_heat_residual)?;
    d.set_item("cole_hopf_velocity_residual", a.cole_hopf_velocity_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_compressible_nsk_korteweg_bd<'py>(
    py: Python<'py>,
    hbar: f64,
    mass: f64,
    mu: f64,
    zeta: f64,
    rho: f64,
    rho_x: f64,
    rho_xx: f64,
    rho_xxx: f64,
    s11: f64,
    s22: f64,
    s33: f64,
    s12: f64,
    s13: f64,
    s23: f64,
    v: f64,
    cs: f64,
    k: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_compressible_nsk_korteweg_bd(
        hbar, mass, mu, zeta, rho, rho_x, rho_xx, rho_xxx, s11, s22, s33, s12, s13, s23, v, cs, k,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("viscous_dissipation", a.viscous_dissipation)?;
    d.set_item("dissipation_split_residual", a.dissipation_split_residual)?;
    d.set_item("korteweg_force_residual", a.korteweg_force_residual)?;
    d.set_item("bd_dual_schubert_residual", a.bd_dual_schubert_residual)?;
    d.set_item("stokes_omega_re", a.stokes_omega_re)?;
    d.set_item("stokes_omega_im", a.stokes_omega_im)?;
    d.set_item("stokes_dispersion_residual", a.stokes_dispersion_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_riccati_grassmann_projection<'py>(
    py: Python<'py>,
    e_val: f64,
    hbar: f64,
    nu: f64,
    k: f64,
    theta: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_riccati_grassmann_projection(e_val, hbar, nu, k, theta)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("orthonormality_residual", a.orthonormality_residual)?;
    d.set_item(
        "horizontal_orthogonality_residual",
        a.horizontal_orthogonality_residual,
    )?;
    d.set_item("gram_rate_residual", a.gram_rate_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_bogoliubov_korteweg_stokes_and_rh<'py>(
    py: Python<'py>,
    hbar: f64,
    mass: f64,
    g0: f64,
    rho0: f64,
    nu: f64,
    zeta: f64,
    k: f64,
    gamma_vort: f64,
    r_vort: f64,
    t_vort: f64,
    div_f_qfim: f64,
    rho_l: f64,
    u_l: f64,
    rho_r: f64,
    u_r: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = navier_stokes::evaluate_bogoliubov_korteweg_stokes_and_rh(
        hbar, mass, g0, rho0, nu, zeta, k, gamma_vort, r_vort, t_vort, div_f_qfim, rho_l, u_l,
        rho_r, u_r,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("bogoliubov_stokes_omega_re", a.bogoliubov_stokes_omega_re)?;
    d.set_item("bogoliubov_stokes_omega_im", a.bogoliubov_stokes_omega_im)?;
    d.set_item(
        "bogoliubov_stokes_dispersion_residual",
        a.bogoliubov_stokes_dispersion_residual,
    )?;
    d.set_item("ddf_bogoliubov_bridge_residual", a.ddf_bogoliubov_bridge_residual)?;
    d.set_item("lamb_oseen_curl_residual", a.lamb_oseen_curl_residual)?;
    d.set_item("isf_spin_tension_gap", a.isf_spin_tension_gap)?;
    d.set_item("rh_shock_speed", a.rh_shock_speed)?;
    d.set_item("rh_mass_flux_residual", a.rh_mass_flux_residual)?;
    d.set_item("rh_momentum_flux_residual", a.rh_momentum_flux_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_einstein_photoelectric<'py>(
    py: Python<'py>,
    h_planck: f64,
    nu: f64,
    e_vac: f64,
    e_fermi: f64,
    intensity: f64,
    area_atom: f64,
    occ_lambda: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = photoelectric::evaluate_einstein_photoelectric(
        h_planck, nu, e_vac, e_fermi, intensity, area_atom, occ_lambda,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("work_function", a.work_function)?;
    d.set_item("threshold_frequency", a.threshold_frequency)?;
    d.set_item("kinetic_energy_max", a.kinetic_energy_max)?;
    d.set_item("emits_electron", a.emits_electron)?;
    d.set_item("classical_rayleigh_delay", a.classical_rayleigh_delay)?;
    d.set_item("mcweeny_purified_occupancy", a.mcweeny_purified_occupancy)?;
    d.set_item("mcweeny_defect_at_half", a.mcweeny_defect_at_half)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_keldysh_strong_field<'py>(
    py: Python<'py>,
    phi_w: f64,
    q_charge: f64,
    e0_amp: f64,
    mass_e: f64,
    omega: f64,
    hbar: f64,
    n_photons: f64,
    s_ati: f64,
    j0: f64,
    x_tunnel: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = photoelectric::evaluate_keldysh_strong_field(
        phi_w, q_charge, e0_amp, mass_e, omega, hbar, n_photons, s_ati, j0, x_tunnel,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("ponderomotive_energy", a.ponderomotive_energy)?;
    d.set_item("keldysh_gamma_sq", a.keldysh_gamma_sq)?;
    d.set_item("keldysh_gamma", a.keldysh_gamma)?;
    d.set_item("ati_peak_energy", a.ati_peak_energy)?;
    d.set_item("tunneling_width", a.tunneling_width)?;
    d.set_item("barrier_kappa", a.barrier_kappa)?;
    d.set_item("osmotic_speed_sq", a.osmotic_speed_sq)?;
    d.set_item("bohm_relative_error", a.bohm_relative_error)?;
    d.set_item("plucker_qfim_relative_error", a.plucker_qfim_relative_error)?;
    d.set_item("coupled_ch1_bohm_speed_sq", a.coupled_ch1_bohm_speed_sq)?;
    d.set_item("coupled_ch3_qfim_speed_sq", a.coupled_ch3_qfim_speed_sq)?;
    d.set_item("coupled_speed_law_residual", a.coupled_speed_law_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_enz_oam_photoemission<'py>(
    py: Python<'py>,
    eps_air: f64,
    eps_enz: f64,
    e0_field: f64,
    theta_rad: f64,
    l_in: i64,
    sigma_sam: i64,
    n_probes: f64,
    f_transverse: f64,
    dp_z: f64,
    p_z: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = photoelectric::evaluate_enz_oam_photoemission(
        eps_air,
        eps_enz,
        e0_field,
        theta_rad,
        l_in,
        sigma_sam,
        n_probes,
        f_transverse,
        dp_z,
        p_z,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("enz_intensity_enhancement", a.enz_intensity_enhancement)?;
    d.set_item("debye_wolf_ez_amplitude", a.debye_wolf_ez_amplitude)?;
    d.set_item("paraxial_jones_ez_rel_error", a.paraxial_jones_ez_rel_error)?;
    d.set_item("total_oam_charge_z", a.total_oam_charge_z)?;
    d.set_item("oam_fubini_study_phi", a.oam_fubini_study_phi)?;
    d.set_item("oam_qfim_phi", a.oam_qfim_phi)?;
    d.set_item("qcrb_variance_at_l", a.qcrb_variance_at_l)?;
    d.set_item("qcrb_variance_at_l1", a.qcrb_variance_at_l1)?;
    d.set_item("euler_gimbal_lock_det_pi_half", a.euler_gimbal_lock_det_pi_half)?;
    d.set_item("poincare_qfim_theta", a.poincare_qfim_theta)?;
    d.set_item("poincare_fs_theta", a.poincare_fs_theta)?;
    d.set_item("vectorial_3d_fisher", a.vectorial_3d_fisher)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_soliton_two_pathway_photoemission<'py>(
    py: Python<'py>,
    amp_nls: f64,
    x: f64,
    t: f64,
    q_charge: f64,
    mass_e: f64,
    omega: f64,
    phi_w: f64,
    p1: f64,
    p2: f64,
    dp1: f64,
    dphi1: f64,
    dphi2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = photoelectric::evaluate_soliton_two_pathway_photoemission(
        amp_nls, x, t, q_charge, mass_e, omega, phi_w, p1, p2, dp1, dphi1, dphi2,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("nls_bright_abs_sq", a.nls_bright_abs_sq)?;
    d.set_item("nls_bright_pde_residual", a.nls_bright_pde_residual)?;
    d.set_item("gpe_dark_pde_residual", a.gpe_dark_pde_residual)?;
    d.set_item("soliton_peak_ponderomotive", a.soliton_peak_ponderomotive)?;
    d.set_item("soliton_local_ponderomotive", a.soliton_local_ponderomotive)?;
    d.set_item("soliton_peak_keldysh_gamma", a.soliton_peak_keldysh_gamma)?;
    d.set_item("coherent_two_pathway_yield", a.coherent_two_pathway_yield)?;
    d.set_item("unphased_gr_pos_yield", a.unphased_gr_pos_yield)?;
    d.set_item("unphased_rel_error", a.unphased_rel_error)?;
    d.set_item("coherent_rel_error", a.coherent_rel_error)?;
    d.set_item("two_channel_phase_variance_val", a.two_channel_phase_variance_val)?;
    d.set_item("qfim_simplex_total", a.qfim_simplex_total)?;
    d.set_item("fubini_study_simplex_total", a.fubini_study_simplex_total)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_audit_polariton_plasmon_photoemission<'py>(
    py: Python<'py>,
    eps_d: f64,
    abs_eps_m: f64,
    wavelength_0: f64,
    q_charge: f64,
    e0_amp: f64,
    mass_e: f64,
    omega: f64,
    phi_w: f64,
    h_nu: f64,
    m_plasmon: f64,
    hbar_wp: f64,
    omega_ph: f64,
    omega_ex: f64,
    rabi_g: f64,
    eps_inf: f64,
    omega_to: f64,
    omega_lo: f64,
    omega_rest: f64,
    x1: f64,
    x2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let a = photoelectric::evaluate_polariton_plasmon_photoemission(
        eps_d,
        abs_eps_m,
        wavelength_0,
        q_charge,
        e0_amp,
        mass_e,
        omega,
        phi_w,
        h_nu,
        m_plasmon,
        hbar_wp,
        omega_ph,
        omega_ex,
        rabi_g,
        eps_inf,
        omega_to,
        omega_lo,
        omega_rest,
        x1,
        x2,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("spp_effective_index_sq", a.spp_effective_index_sq)?;
    d.set_item("spp_skin_depth_ratio", a.spp_skin_depth_ratio)?;
    d.set_item("spp_gr24_channel_ratio", a.spp_gr24_channel_ratio)?;
    d.set_item(
        "spp_conductor_to_dielectric_bohm_ratio",
        a.spp_conductor_to_dielectric_bohm_ratio,
    )?;
    d.set_item("spp_mode_area_compression", a.spp_mode_area_compression)?;
    d.set_item("spp_keldysh_gamma_sq", a.spp_keldysh_gamma_sq)?;
    d.set_item("free_keldysh_gamma_sq", a.free_keldysh_gamma_sq)?;
    d.set_item("bulk_plasmon_enz_permittivity", a.bulk_plasmon_enz_permittivity)?;
    d.set_item(
        "plasmon_satellite_kinetic_energy",
        a.plasmon_satellite_kinetic_energy,
    )?;
    d.set_item("polariton_up_lp_splitting", a.polariton_up_lp_splitting)?;
    d.set_item(
        "polariton_hopfield_photon_weight",
        a.polariton_hopfield_photon_weight,
    )?;
    d.set_item(
        "polariton_hopfield_matter_weight",
        a.polariton_hopfield_matter_weight,
    )?;
    d.set_item("lst_enz_permittivity_lo", a.lst_enz_permittivity_lo)?;
    d.set_item(
        "lst_reststrahlen_permittivity",
        a.lst_reststrahlen_permittivity,
    )?;
    d.set_item("vrc_resonant_norm_sq", a.vrc_resonant_norm_sq)?;
    d.set_item("vrc_resonant_fs_x1", a.vrc_resonant_fs_x1)?;
    d.set_item("vrc_resonant_qfim_x1", a.vrc_resonant_qfim_x1)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_antimatter_alpha_g<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let suite = antimatter_gravity::evaluate_alpha_g_model_suite()
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("total_sigma", suite.total_sigma)?;
    d.set_item("calibrated_sigma_b", suite.calibrated_sigma_b)?;
    d.set_item("e_gamma_kev", suite.e_gamma_kev)?;
    d.set_item("two_photon_invariant_mass_kev", suite.two_photon_invariant_mass_kev)?;
    d.set_item(
        "witten_gamma_conf_2sigma_upper_bound_inv_m",
        suite.witten_gamma_conf_2sigma_upper_bound_inv_m,
    )?;
    d.set_item(
        "witten_gamma_conf_2sigma_lower_bound_inv_m",
        suite.witten_gamma_conf_2sigma_lower_bound_inv_m,
    )?;
    d.set_item("bias_scan_g", suite.bias_scan_g)?;
    d.set_item("p_down_normal_wep", suite.p_down_normal_wep)?;
    d.set_item("p_down_zero_g", suite.p_down_zero_g)?;
    d.set_item("p_down_antigravity", suite.p_down_antigravity)?;
    let model_list = PyList::empty(py);
    for m_eval in suite.models {
        let md = PyDict::new(py);
        md.set_item("model_name", m_eval.model_name)?;
        md.set_item("predicted_a_over_g0", m_eval.predicted_a_over_g0)?;
        md.set_item("eta_act_gamma", m_eval.eta_act_gamma)?;
        md.set_item(
            "active_mass_deficit_fraction",
            m_eval.active_mass_deficit_fraction,
        )?;
        md.set_item("z_score", m_eval.z_score)?;
        md.set_item("chi_sq", m_eval.chi_sq)?;
        md.set_item("consistent_within_2sigma", m_eval.consistent_within_2sigma)?;
        md.set_item("active_mass_conserved", m_eval.active_mass_conserved)?;
        md.set_item(
            "zero_bias_downward_fraction",
            m_eval.zero_bias_downward_fraction,
        )?;
        model_list.append(md)?;
    }
    d.set_item("models", model_list)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_celestial_ir_and_turner_model16<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = riemann_spectral::audit_celestial_ir_and_turner_model16();
    let d = PyDict::new(py);
    d.set_item("rg_sigma_dev_su3", rep.rg_sigma_dev_su3)?;
    d.set_item("rg_casimir_im_nonzero", rep.rg_casimir_im_nonzero)?;
    d.set_item("k_ir_uv_at_zero", rep.k_ir_uv_at_zero)?;
    d.set_item("k_ir_uv_at_one", rep.k_ir_uv_at_one)?;
    d.set_item("k_ir_uv_unreg_limit_diff", rep.k_ir_uv_unreg_limit_diff)?;
    d.set_item("kl_mellin_mgap_1", rep.kl_mellin_mgap_1)?;
    d.set_item("kl_mellin_mgap_0_vs_gamma", rep.kl_mellin_mgap_0_vs_gamma)?;
    d.set_item("kl_mellin_delta1_mgap_half", rep.kl_mellin_delta1_mgap_half)?;
    d.set_item(
        "yukawa_mellin_quad_vs_gamma_diff",
        rep.yukawa_mellin_quad_vs_gamma_diff,
    )?;
    d.set_item("s_ir_zero", rep.s_ir_zero)?;
    d.set_item("s_ir_half", rep.s_ir_half)?;
    d.set_item(
        "s_ir_quadratic_margin_half",
        rep.s_ir_quadratic_margin_half,
    )?;
    d.set_item(
        "model16_uv_core_vs_ir_gap_ordering",
        rep.model16_uv_core_vs_ir_gap_ordering,
    )?;
    d.set_item("g16_classical", rep.g16_classical)?;
    d.set_item("g16_off_line_positive", rep.g16_off_line_positive)?;
    d.set_item(
        "model16a_mercury_arcsec_cy",
        rep.model16a_mercury_arcsec_cy,
    )?;
    d.set_item(
        "model16b_mercury_arcsec_cy",
        rep.model16b_mercury_arcsec_cy,
    )?;
    d.set_item("model16_rel_err_vs_gr", rep.model16_rel_err_vs_gr)?;
    d.set_item(
        "model16_solar_light_bending_arcsec",
        rep.model16_solar_light_bending_arcsec,
    )?;
    d.set_item("model16a_gw_below_gap", rep.model16a_gw_below_gap)?;
    d.set_item("model16b_gw_gapless_ratio", rep.model16b_gw_gapless_ratio)?;
    d.set_item(
        "model16a_active_laser_deflection",
        rep.model16a_active_laser_deflection,
    )?;
    d.set_item(
        "model16b_active_laser_deflection",
        rep.model16b_active_laser_deflection,
    )?;
    d.set_item("d_cft_4d_re_delta", rep.d_cft_4d_re_delta)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_yang_mills_higgs_cpt<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = yang_mills_higgs_cpt::audit_yang_mills_higgs_cpt();
    let d = PyDict::new(py);
    d.set_item("su3_beta0", rep.su3_beta0)?;
    d.set_item("lambda_ym_gev", rep.lambda_ym_gev)?;
    d.set_item("toupin_m1_mev", rep.toupin_m1_mev)?;
    d.set_item("toupin_sugawara_m1_mev", rep.toupin_sugawara_m1_mev)?;
    d.set_item(
        "casimir_suppression_c2_3_over_c2_0",
        rep.casimir_suppression_c2_3_over_c2_0,
    )?;
    d.set_item(
        "strong_coupling_gap_lower_bound",
        rep.strong_coupling_gap_lower_bound,
    )?;
    d.set_item("haar_projector_idemp_err", rep.haar_projector_idemp_err)?;
    d.set_item("haar_projector_herm_err", rep.haar_projector_herm_err)?;
    d.set_item(
        "haar_projector_nonsinglet_max",
        rep.haar_projector_nonsinglet_max,
    )?;
    d.set_item(
        "s3_haar_projector_idemp_err",
        rep.s3_haar_projector_idemp_err,
    )?;
    d.set_item("s3_haar_projector_trace", rep.s3_haar_projector_trace)?;
    d.set_item(
        "s3_haar_projector_2d_irrep_res",
        rep.s3_haar_projector_2d_irrep_res,
    )?;
    d.set_item("vev_gev", rep.higgs_ssb.vev_gev)?;
    d.set_item("m_h_gev", rep.higgs_ssb.m_h_gev)?;
    d.set_item("m_w_gev", rep.higgs_ssb.m_w_gev)?;
    d.set_item("m_z_gev", rep.higgs_ssb.m_z_gev)?;
    d.set_item("sin_sq_theta_w", rep.higgs_ssb.sin_sq_theta_w)?;
    d.set_item("rho_ew", rep.higgs_ssb.rho_ew)?;
    d.set_item(
        "tadpole_expansion_residual",
        rep.higgs_ssb.tadpole_expansion_residual,
    )?;
    d.set_item("jarlskog_sm", rep.jarlskog_sm)?;
    d.set_item("jarlskog_degenerate_zero", rep.jarlskog_degenerate_zero)?;
    d.set_item(
        "jarlskog_physical_splitting_nonzero",
        rep.jarlskog_physical_splitting_nonzero,
    )?;
    d.set_item("higgs_cp_asym_sm", rep.higgs_cp_asym_sm)?;
    d.set_item("higgs_cp_asym_bsm", rep.higgs_cp_asym_bsm)?;
    d.set_item(
        "sakharov_equilibrium_baryon_trace",
        rep.sakharov_equilibrium_baryon_trace,
    )?;
    d.set_item(
        "sakharov_out_of_equilibrium_baryon_trace",
        rep.sakharov_out_of_equilibrium_baryon_trace,
    )?;
    d.set_item("jost_antiunitary_err", rep.jost_antiunitary_err)?;
    d.set_item("jost_involution_sign", rep.jost_involution_sign)?;
    d.set_item("jost_involution_err", rep.jost_involution_err)?;
    d.set_item("jost_cpt_commutator_err", rep.jost_cpt_commutator_err)?;
    d.set_item("jost_mass_equality_err", rep.jost_mass_equality_err)?;
    d.set_item(
        "jost_fermionic_kramers_mass_err",
        rep.jost_fermionic_kramers_mass_err,
    )?;
    d.set_item(
        "cp_violation_norm_when_delta_nonzero",
        rep.cp_violation_norm_when_delta_nonzero,
    )?;
    d.set_item(
        "t_violation_norm_when_delta_nonzero",
        rep.t_violation_norm_when_delta_nonzero,
    )?;
    d.set_item(
        "cp_t_commutator_zero_when_delta_zero",
        rep.cp_t_commutator_zero_when_delta_zero,
    )?;
    d.set_item("lattice_spacing_beta58", rep.lattice_spacing_beta58)?;
    d.set_item("lattice_spacing_beta62", rep.lattice_spacing_beta62)?;
    d.set_item(
        "lattice_spacing_two_loop_beta62",
        rep.lattice_spacing_two_loop_beta62,
    )?;
    d.set_item(
        "strong_coupling_breakdown_at_18",
        rep.strong_coupling_breakdown_at_18,
    )?;
    d.set_item(
        "os_reflection_factorization_err",
        rep.os_reflection_factorization_err,
    )?;
    d.set_item("os_reflection_min_quad", rep.os_reflection_min_quad)?;
    d.set_item("os_min_principal_minor", rep.os_min_principal_minor)?;
    d.set_item("os_effective_mass_gev", rep.os_effective_mass_gev)?;
    d.set_item("os_clustering_excess", rep.os_clustering_excess)?;
    d.set_item(
        "toupin_gko_max_mev_at_220",
        rep.toupin_gko_max_mev_at_220,
    )?;
    d.set_item(
        "toupin_k_eff_for_lattice_1610",
        rep.toupin_k_eff_for_lattice_1610,
    )?;
    d.set_item("toupin_k_eff_mass_err", rep.toupin_k_eff_mass_err)?;
    d.set_item(
        "atlas_higgs_cp_max_kappatilde",
        rep.atlas_higgs_cp_max_kappatilde,
    )?;
    d.set_item("ewpt_sm_phic_over_tc", rep.ewpt_sm_phic_over_tc)?;
    d.set_item("ewpt_bsm_phic_over_tc", rep.ewpt_bsm_phic_over_tc)?;
    d.set_item("ewpt_bsm_degeneracy_err", rep.ewpt_bsm_degeneracy_err)?;
    d.set_item(
        "ewpt_bsm_barrier_height_over_tc4",
        rep.ewpt_bsm_barrier_height_over_tc4,
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qci_one_shot_sysid<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let (cb_gram_det, cb_plucker_sq) = quantum_causal_inference::osid_cauchy_binet_2x3_gram_and_plucker(
        [1.2, -0.5, 2.3],
        [0.4, 1.7, -0.9],
    );
    let ac = quantum_causal_inference::audit_osid_allen_cahn_pde();
    let lor = quantum_causal_inference::audit_osid_lorenz_ode();
    let mat = quantum_causal_inference::audit_osid_matrix_circulant_hankel_and_switch();
    let qjl = quantum_causal_inference::audit_osid_noisy_jeffrey_qfim_landauer();
    let d = PyDict::new(py);
    d.set_item("cb_gram_det", cb_gram_det)?;
    d.set_item("cb_plucker_sq", cb_plucker_sq)?;
    d.set_item("ac_generic_rank", ac.generic_rank)?;
    d.set_item("ac_generic_coeffs", ac.generic_coeffs.to_vec())?;
    d.set_item("ac_generic_max_coeff_err", ac.generic_max_coeff_err)?;
    d.set_item("ac_generic_sigma_min", ac.generic_sigma_min)?;
    d.set_item("ac_generic_gram_det", ac.generic_gram_det)?;
    d.set_item("ac_degenerate_rank", ac.degenerate_rank)?;
    d.set_item("ac_degenerate_sigma_min", ac.degenerate_sigma_min)?;
    d.set_item("ac_degenerate_gram_det", ac.degenerate_gram_det)?;
    d.set_item("ac_cross_lag_q4_residual", ac.cross_lag_q4_residual)?;
    d.set_item("lorenz_rank", lor.rank)?;
    d.set_item("lorenz_recovered_sigma", lor.recovered_sigma)?;
    d.set_item("lorenz_recovered_rho", lor.recovered_rho)?;
    d.set_item("lorenz_recovered_beta", lor.recovered_beta)?;
    d.set_item("lorenz_max_param_err", lor.max_param_err)?;
    d.set_item("lorenz_sigma_min", lor.sigma_min)?;
    d.set_item("lorenz_obs_confounded_slope", lor.obs_confounded_slope)?;
    d.set_item("lorenz_do_deconfounded_slope", lor.do_deconfounded_slope)?;
    d.set_item("lorenz_abduced_exogenous_u", lor.abduced_exogenous_u)?;
    d.set_item("circulant_rank_1shot", mat.circulant_rank_1shot)?;
    d.set_item("circulant_max_err", mat.circulant_max_err)?;
    d.set_item("circulant_gram_det", mat.circulant_gram_det)?;
    d.set_item("circulant_n40_rank", mat.circulant_n40_rank)?;
    d.set_item("circulant_n40_max_err", mat.circulant_n40_max_err)?;
    d.set_item("hankel_1shot_rows", mat.hankel_1shot_rows)?;
    d.set_item("hankel_1shot_cols", mat.hankel_1shot_cols)?;
    d.set_item("hankel_1shot_rank", mat.hankel_1shot_rank)?;
    d.set_item("hankel_2shot_rank", mat.hankel_2shot_rank)?;
    d.set_item("hankel_2shot_max_err", mat.hankel_2shot_max_err)?;
    d.set_item("hankel_n40_1shot_rank", mat.hankel_n40_1shot_rank)?;
    d.set_item("hankel_n40_2shot_rank", mat.hankel_n40_2shot_rank)?;
    d.set_item("hankel_n40_2shot_max_err", mat.hankel_n40_2shot_max_err)?;
    d.set_item("hankel_2x2_two_probe_det", mat.hankel_2x2_two_probe_det)?;
    d.set_item("switch_e_sym", mat.switch_e_sym)?;
    d.set_item("switch_e_anti", mat.switch_e_anti)?;
    d.set_item("switch_plucker_ratio", mat.switch_plucker_ratio)?;
    d.set_item("vrc_destructive_minor", mat.vrc_destructive_minor)?;
    d.set_item("jeffrey_do_estimate", qjl.jeffrey_do_estimate)?;
    d.set_item("quantum_jeffrey_phase_avg", qjl.quantum_jeffrey_phase_avg)?;
    d.set_item("qfim", qjl.qfim)?;
    d.set_item("qcrb_1shot_var_bound", qjl.qcrb_1shot_var_bound)?;
    d.set_item("qcrb_4shot_var_bound", qjl.qcrb_4shot_var_bound)?;
    d.set_item("landauer_1shot_closed_heat", qjl.landauer_1shot_closed_heat)?;
    d.set_item("landauer_10shot_closed_heat", qjl.landauer_10shot_closed_heat)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qci_one_shot_sysid_literature_benchmarks<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let duf = quantum_causal_inference::audit_osid_duffing_oscillator();
    let pdes = quantum_causal_inference::audit_osid_2d_pdes_allen_cahn_elliptic_ns();
    let qr = quantum_causal_inference::audit_osid_qi_ranard_hamiltonian();
    let zg = quantum_causal_inference::audit_osid_zhao_and_goswami_literature_benchmarks();
    let d = PyDict::new(py);
    d.set_item("duffing_rank", duf.rank)?;
    d.set_item("duffing_theta_udd", duf.theta_udd)?;
    d.set_item("duffing_alpha", duf.recovered_alpha)?;
    d.set_item("duffing_delta", duf.recovered_delta)?;
    d.set_item("duffing_beta", duf.recovered_beta)?;
    d.set_item("duffing_gamma", duf.recovered_gamma)?;
    d.set_item("duffing_max_coeff_err", duf.max_coeff_err)?;
    d.set_item("duffing_sigma_min", duf.sigma_min)?;
    d.set_item("allen_cahn_2d_rank", pdes.allen_cahn_2d_rank)?;
    d.set_item("allen_cahn_2d_max_coeff_err", pdes.allen_cahn_2d_max_coeff_err)?;
    d.set_item("elliptic_coprime_rank", pdes.elliptic_coprime_rank)?;
    d.set_item("elliptic_coprime_gram_det", pdes.elliptic_coprime_gram_det)?;
    d.set_item("elliptic_coprime_ray_residual", pdes.elliptic_coprime_ray_residual)?;
    d.set_item("elliptic_multimode_rank", pdes.elliptic_multimode_rank)?;
    d.set_item("elliptic_multimode_max_err", pdes.elliptic_multimode_max_err)?;
    d.set_item("ns_continuity_rank", pdes.ns_continuity_rank)?;
    d.set_item("ns_continuity_sigma4", pdes.ns_continuity_sigma4)?;
    d.set_item("ns_continuity_max_coeff_err", pdes.ns_continuity_max_coeff_err)?;
    d.set_item("ns_momentum_rank", pdes.ns_momentum_rank)?;
    d.set_item("ns_momentum_recovered_nu", pdes.ns_momentum_recovered_nu)?;
    d.set_item("ns_momentum_max_coeff_err", pdes.ns_momentum_max_coeff_err)?;
    d.set_item("qi_ranard_num_qubits", qr.num_qubits)?;
    d.set_item("qi_ranard_local_basis_dim", qr.local_basis_dim)?;
    d.set_item("qi_ranard_hilbert_dim", qr.hilbert_dim)?;
    d.set_item("qi_ranard_lambda1", qr.correlation_lambda1)?;
    d.set_item("qi_ranard_lambda2", qr.correlation_lambda2)?;
    d.set_item("qi_ranard_angle_err_rad", qr.projective_angle_err_rad)?;
    d.set_item("qi_ranard_max_scaled_coeff_err", qr.max_scaled_coeff_err)?;
    d.set_item("qi_ranard_dk_lhs", qr.qi_ranard_dk_lhs)?;
    d.set_item("qi_ranard_dk_rhs", qr.qi_ranard_dk_rhs)?;
    d.set_item("bairey_commutator_residual", qr.bairey_commutator_residual)?;
    d.set_item("bairey_ktk_lambda1", qr.bairey_ktk_lambda1)?;
    d.set_item("bairey_ktk_lambda2", qr.bairey_ktk_lambda2)?;
    d.set_item("bairey_recovered_max_err", qr.bairey_recovered_max_err)?;
    d.set_item("zhao_n5_switch_fisher", zg.zhao_n5_switch_fisher)?;
    d.set_item("zhao_n5_switch_rmse_ideal", zg.zhao_n5_switch_rmse_ideal)?;
    d.set_item("zhao_n5_switch_rmse_het", zg.zhao_n5_switch_rmse_het)?;
    d.set_item("zhao_n5_fixed_heisenberg_bound", zg.zhao_n5_fixed_heisenberg_bound)?;
    d.set_item("zhao_n15_switch_fisher", zg.zhao_n15_switch_fisher)?;
    d.set_item("zhao_n15_switch_rmse_ideal", zg.zhao_n15_switch_rmse_ideal)?;
    d.set_item("zhao_n15_fixed_heisenberg_bound", zg.zhao_n15_fixed_heisenberg_bound)?;
    d.set_item("zhao_n15_advantage_ratio", zg.zhao_n15_advantage_ratio)?;
    d.set_item("goswami_ideal_witness", zg.goswami_ideal_witness)?;
    d.set_item("goswami_exp_witness", zg.goswami_exp_witness)?;
    d.set_item("goswami_sigma", zg.goswami_sigma)?;
    d.set_item("goswami_z_ideal_bound", zg.goswami_z_ideal_bound)?;
    d.set_item("goswami_z_misaligned_bound", zg.goswami_z_misaligned_bound)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qci_one_shot_sysid_sato_pdes<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let s = quantum_causal_inference::audit_osid_sato_kp2_kdv_akns_solitons();
    let d = PyDict::new(py);
    d.set_item("kp2_top_cell_rank", s.kp2_top_cell_rank)?;
    d.set_item("kp2_top_cell_sigma_min", s.kp2_top_cell_sigma_min)?;
    d.set_item("kp2_top_cell_max_coeff_err", s.kp2_top_cell_max_coeff_err)?;
    d.set_item("kp2_far_field_u", s.kp2_far_field_u)?;
    d.set_item("kp2_far_field_residual", s.kp2_far_field_residual)?;
    d.set_item("kdv2_on_kp2_dict_rank", s.kdv2_on_kp2_dict_rank)?;
    d.set_item("kdv2_on_kp2_dict_sigma_min", s.kdv2_on_kp2_dict_sigma_min)?;
    d.set_item("kdv2_subdict_rank", s.kdv2_subdict_rank)?;
    d.set_item("kdv2_subdict_max_coeff_err", s.kdv2_subdict_max_coeff_err)?;
    d.set_item("kdv1_traveling_wave_rank", s.kdv1_traveling_wave_rank)?;
    d.set_item("kdv1_on_3term_kdv_rank", s.kdv1_on_3term_kdv_rank)?;
    d.set_item("kdv1_on_3term_sigma_min", s.kdv1_on_3term_sigma_min)?;
    d.set_item("kdv3_on_kp2_dict_rank", s.kdv3_on_kp2_dict_rank)?;
    d.set_item("kdv3_on_3term_kdv_rank", s.kdv3_on_3term_kdv_rank)?;
    d.set_item("kdv3_max_coeff_err", s.kdv3_max_coeff_err)?;
    d.set_item("kdv3_far_field_residual", s.kdv3_far_field_residual)?;
    d.set_item("kdv4_on_3term_kdv_rank", s.kdv4_on_3term_kdv_rank)?;
    d.set_item("kdv4_max_coeff_err", s.kdv4_max_coeff_err)?;
    d.set_item("gr25_kp2_rank", s.gr25_kp2_rank)?;
    d.set_item("gr25_kp2_max_coeff_err", s.gr25_kp2_max_coeff_err)?;
    d.set_item("gr36_kp2_rank", s.gr36_kp2_rank)?;
    d.set_item("gr36_kp2_max_coeff_err", s.gr36_kp2_max_coeff_err)?;
    d.set_item("akns_bright_rank", s.akns_bright_rank)?;
    d.set_item("akns_bright_cxx", s.akns_bright_cxx)?;
    d.set_item("akns_bright_g", s.akns_bright_g)?;
    d.set_item("akns_bright_max_err", s.akns_bright_max_err)?;
    d.set_item("akns_dark_rank", s.akns_dark_rank)?;
    d.set_item("akns_dark_cxx", s.akns_dark_cxx)?;
    d.set_item("akns_dark_g", s.akns_dark_g)?;
    d.set_item("akns_dark_max_err", s.akns_dark_max_err)?;
    d.set_item("qfim_forward_only", s.qfim_forward_only)?;
    d.set_item("qfim_six_channel_total", s.qfim_six_channel_total)?;
    d.set_item("qcrb_forward_only_1shot", s.qcrb_forward_only_1shot)?;
    d.set_item("qcrb_six_channel_1shot", s.qcrb_six_channel_1shot)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_mlgru_qci_ncm_benchmarks<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = quantum_causal_inference::audit_mlgru_qci_ncm_literature_benchmarks();
    let d = PyDict::new(py);
    d.set_item("ternary_bits_per_weight", a.ternary_bits_per_weight)?;
    d.set_item(
        "gpu_1_3b_train_mem_reduction_frac",
        a.gpu_1_3b_train_mem_reduction_frac,
    )?;
    d.set_item("bitblas_13b_inf_mem_ratio", a.bitblas_13b_inf_mem_ratio)?;
    d.set_item("bitblas_13b_latency_speedup", a.bitblas_13b_latency_speedup)?;
    d.set_item(
        "loihi2_1chip_vs_qwen2_throughput_ratio",
        a.loihi2_1chip_vs_qwen2_throughput_ratio,
    )?;
    d.set_item(
        "loihi2_1chip_vs_qwen2_energy_ratio",
        a.loihi2_1chip_vs_qwen2_energy_ratio,
    )?;
    d.set_item(
        "loihi2_multichip_vs_1chip_throughput_ratio",
        a.loihi2_multichip_vs_1chip_throughput_ratio,
    )?;
    d.set_item(
        "nature_headline_throughput_ratio",
        a.nature_headline_throughput_ratio,
    )?;
    d.set_item("nature_headline_energy_ratio", a.nature_headline_energy_ratio)?;
    d.set_item("dlm_128_full_attn_ops", a.dlm_128_full_attn_ops)?;
    d.set_item("mlgru_ncm_4level_ternary_ops", a.mlgru_ncm_4level_ternary_ops)?;
    d.set_item(
        "mlgru_ncm_4level_active_ops_at_35pct_sparsity",
        a.mlgru_ncm_4level_active_ops_at_35pct_sparsity,
    )?;
    d.set_item("mlgru_ncm_vs_dlm_op_ratio", a.mlgru_ncm_vs_dlm_op_ratio)?;
    d.set_item(
        "mlgru_ncm_vs_dlm_active_op_ratio",
        a.mlgru_ncm_vs_dlm_active_op_ratio,
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_mlgru_full_cell_step<'py>(
    py: Python<'py>,
    x: Vec<f64>,
    w_f: Vec<i8>,
    b_f: f64,
    w_c: Vec<i8>,
    b_c: f64,
    w_g: Vec<i8>,
    b_g: f64,
    w_o: i8,
    b_o: f64,
    h_prev: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (f_t, c_t, h_t, o_t) = quantum_causal_inference::mlgru_full_cell_step(
        &x, &w_f, b_f, &w_c, b_c, &w_g, b_g, w_o, b_o, h_prev,
    );
    let d = PyDict::new(py);
    d.set_item("f_t", f_t)?;
    d.set_item("c_t", c_t)?;
    d.set_item("h_t", h_t)?;
    d.set_item("o_t", o_t)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_mlgru_qci_ncm_graphrag_and_kgc<'py>(
    py: Python<'py>,
    s_taut: f64,
    f_t: f64,
    h_prev: f64,
    c_do: f64,
    gamma_coh: f64,
    x1: f64,
    x2: f64,
    k: f64,
    frob_overlap_sq: f64,
    u_h: (f64, f64),
    cos_r: f64,
    sin_r: f64,
    u_t: (f64, f64),
    sigma2: f64,
    w_a_re: f64,
    w_a_im: f64,
    w_b_re: f64,
    w_b_im: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let graphrag_score = quantum_causal_inference::mlgru_qci_graphrag_score(
        s_taut, f_t, h_prev, c_do, gamma_coh, x1, x2,
    );
    let kgc_base = quantum_causal_inference::tautological_bundle_kgc_score(
        k,
        frob_overlap_sq,
        [u_h.0, u_h.1],
        cos_r,
        sin_r,
        [u_t.0, u_t.1],
        sigma2,
        f_t,
        h_prev,
        c_do,
    );
    let kgc_coherent = quantum_causal_inference::mlgru_qci_ncm_coherent_kgc_score(
        kgc_base, w_a_re, w_a_im, w_b_re, w_b_im,
    );
    let d = PyDict::new(py);
    d.set_item("graphrag_score", graphrag_score)?;
    d.set_item("kgc_base", kgc_base)?;
    d.set_item("kgc_coherent", kgc_coherent)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_mlgru_rmsnorm_and_parallel_scan<'py>(
    py: Python<'py>,
    x: Vec<f64>,
    f_seq: Vec<f64>,
    c_seq: Vec<f64>,
    h_0: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let x_q = quantum_causal_inference::mlgru_rmsnorm_bitlinear_quantize(&x, 1e-6);
    let scan_h = quantum_causal_inference::mlgru_parallel_scan(&f_seq, &c_seq, h_0);
    let mut seq_h = Vec::with_capacity(scan_h.len());
    let mut h_cur = h_0;
    for (&f_t, &c_t) in f_seq.iter().zip(c_seq.iter()) {
        h_cur = quantum_causal_inference::mlgru_state_step(f_t, h_cur, c_t);
        seq_h.push(h_cur);
    }
    let max_scan_seq_err = scan_h
        .iter()
        .zip(seq_h.iter())
        .map(|(a, b)| (a - b).abs())
        .fold(0.0_f64, f64::max);
    let d = PyDict::new(py);
    d.set_item("x_quantized", x_q)?;
    d.set_item("scan_h", scan_h)?;
    d.set_item("max_scan_seq_err", max_scan_seq_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_mlgru_quantize_and_benchmark_alternatives<'py>(
    py: Python<'py>,
    w: Vec<f64>,
    l_seq: usize,
    k_levels: usize,
    d_model: usize,
    t_dlm_steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let (s_w, w_q, sparsity, rel_err) =
        quantum_causal_inference::mlgru_bitlinear_weight_quantize(&w);
    let b = quantum_causal_inference::benchmark_mlgru_qci_ncm_vs_alternatives(
        l_seq,
        k_levels,
        d_model,
        t_dlm_steps,
    );
    let d = PyDict::new(py);
    d.set_item("s_w", s_w)?;
    d.set_item("w_q", w_q)?;
    d.set_item("sparsity", sparsity)?;
    d.set_item("rel_l2_err", rel_err)?;
    d.set_item("ar_nfe", b.ar_nfe)?;
    d.set_item("dlm_nfe", b.dlm_nfe)?;
    d.set_item("ncm_nfe", b.ncm_nfe)?;
    d.set_item("mlgru_nfe", b.mlgru_nfe)?;
    d.set_item("mlgru_qci_ncm_nfe", b.mlgru_qci_ncm_nfe)?;
    d.set_item("ar_attn_fp_ops", b.ar_attn_fp_ops)?;
    d.set_item("dlm_attn_fp_ops", b.dlm_attn_fp_ops)?;
    d.set_item("ncm_attn_fp_ops", b.ncm_attn_fp_ops)?;
    d.set_item("mlgru_ternary_ops", b.mlgru_ternary_ops)?;
    d.set_item("mlgru_qci_ncm_ternary_ops", b.mlgru_qci_ncm_ternary_ops)?;
    d.set_item("mlgru_qci_ncm_vs_dlm_op_ratio", b.mlgru_qci_ncm_vs_dlm_op_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_benchmark_mlgru_qci_ncm_arch<'py>(
    py: Python<'py>,
    d_model: usize,
    iters: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let r = mlgru_arch::run_mlgru_qci_ncm_arch_benchmark(d_model, iters);
    let d = PyDict::new(py);
    d.set_item("arch_name", r.arch_name)?;
    d.set_item("d_model", r.d_model)?;
    d.set_item("iters", r.iters)?;
    d.set_item("dense_fp64_matmul_us", r.dense_fp64_matmul_us)?;
    d.set_item("scalar_ternary_us", r.scalar_ternary_us)?;
    d.set_item("arch_simd_ternary_us", r.arch_simd_ternary_us)?;
    d.set_item(
        "packed_2bit_f32_avx2_matvec_us",
        r.packed_2bit_f32_avx2_matvec_us,
    )?;
    d.set_item("dense_f32_matvec_us", r.dense_f32_matvec_us)?;
    d.set_item(
        "packed_2bit_vs_dense_matvec_speedup",
        r.packed_2bit_vs_dense_matvec_speedup,
    )?;
    d.set_item("packed_2bit_mem_bytes", r.packed_2bit_mem_bytes)?;
    d.set_item("bf16_mem_bytes", r.bf16_mem_bytes)?;
    d.set_item("arch_simd_vs_dense_speedup", r.arch_simd_vs_dense_speedup)?;
    d.set_item("arch_simd_vs_scalar_speedup", r.arch_simd_vs_scalar_speedup)?;
    d.set_item("qci_ncm_mlgru_4level_us", r.qci_ncm_mlgru_4level_us)?;
    d.set_item("ncm_quadratic_attn_4level_us", r.ncm_quadratic_attn_4level_us)?;
    d.set_item(
        "qci_ncm_mlgru_vs_ncm_attn_speedup",
        r.qci_ncm_mlgru_vs_ncm_attn_speedup,
    )?;
    d.set_item("max_arch_vs_scalar_err", r.max_arch_vs_scalar_err)?;
    d.set_item("vrc_destructive_residual", r.vrc_destructive_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_mlgru_ternary_matmul_f64(
    a: Vec<f64>,
    w_i8: Vec<i8>,
    m: usize,
    k: usize,
    n: usize,
) -> PyResult<Vec<f64>> {
    if a.len() != m * k || w_i8.len() != n * k {
        return Err(PyValueError::new_err(format!(
            "Shape mismatch: a.len()={}, expected {}, w_i8.len()={}, expected {}",
            a.len(),
            m * k,
            w_i8.len(),
            n * k
        )));
    }
    Ok(mlgru_arch::ternary_matmul_f64_arch(&a, &w_i8, m, k, n))
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_mlgru_packed_matvec_f32(
    w_i8: Vec<i8>,
    rows: usize,
    cols: usize,
    scale: f32,
    x: Vec<f32>,
) -> PyResult<Vec<f32>> {
    if w_i8.len() != rows * cols || x.len() != cols {
        return Err(PyValueError::new_err(format!(
            "Shape mismatch: w_i8.len()={}, expected {}, x.len()={}, expected {}",
            w_i8.len(),
            rows * cols,
            x.len(),
            cols
        )));
    }
    let packed = mlgru_arch::PackedTernaryMatrix::from_i8(&w_i8, rows, cols, scale);
    let mut out = vec![0.0_f32; rows];
    packed.matvec_f32(&x, &mut out);
    Ok(out)
}

#[cfg(feature = "python")]
fn hosted_summary_to_pydict<'py>(
    py: Python<'py>,
    rep: mlgru_host::HostedModelSummary,
) -> PyResult<Bound<'py, PyDict>> {
    let d = PyDict::new(py);
    d.set_item("format", rep.format)?;
    d.set_item("architecture", rep.architecture)?;
    d.set_item("hidden_size", rep.hidden_size)?;
    d.set_item("num_hidden_layers", rep.num_hidden_layers)?;
    d.set_item("n_layers_benchmarked", rep.n_layers_benchmarked)?;
    d.set_item("mean_sparsity", rep.mean_sparsity)?;
    d.set_item("mean_cosine_sim", rep.mean_cosine_sim)?;
    d.set_item("total_orig_bytes", rep.total_orig_bytes)?;
    d.set_item("total_bf16_bytes", rep.total_bf16_bytes)?;
    d.set_item("total_packed_2bit_bytes", rep.total_packed_2bit_bytes)?;
    d.set_item("compression_vs_bf16", rep.compression_vs_bf16)?;
    d.set_item("compression_vs_orig", rep.compression_vs_orig)?;
    d.set_item("total_avx2_us", rep.total_avx2_us)?;
    d.set_item("projected_tok_per_s", rep.projected_tok_per_s)?;
    d.set_item("steady_state_tok_per_s", rep.steady_state_tok_per_s)?;
    d.set_item("max_abs_err_vs_ref", rep.max_abs_err_vs_ref)?;
    let layers = PyList::empty(py);
    for l in rep.layers {
        let ld = PyDict::new(py);
        ld.set_item("name", l.name)?;
        ld.set_item("rows", l.rows)?;
        ld.set_item("cols", l.cols)?;
        ld.set_item("scale", l.scale)?;
        ld.set_item("sparsity", l.sparsity)?;
        ld.set_item("cosine_sim", l.cosine_sim)?;
        ld.set_item("orig_bytes", l.orig_bytes)?;
        ld.set_item("bf16_bytes", l.bf16_bytes)?;
        ld.set_item("packed_2bit_bytes", l.packed_2bit_bytes)?;
        ld.set_item("avx2_matvec_us", l.avx2_matvec_us)?;
        ld.set_item("max_abs_err_vs_ref", l.max_abs_err_vs_ref)?;
        layers.append(ld)?;
    }
    d.set_item("layers", layers)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (model_dir, max_layers=None, n_threads=1))]
fn py_host_safetensors_mlgru<'py>(
    py: Python<'py>,
    model_dir: String,
    max_layers: Option<usize>,
    n_threads: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep =
        mlgru_host::host_safetensors_dir(std::path::Path::new(&model_dir), max_layers, n_threads)
            .map_err(PyValueError::new_err)?;
    hosted_summary_to_pydict(py, rep)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (gguf_path, max_layers=None, n_threads=1))]
fn py_host_gguf_mlgru<'py>(
    py: Python<'py>,
    gguf_path: String,
    max_layers: Option<usize>,
    n_threads: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = mlgru_host::host_gguf_file(std::path::Path::new(&gguf_path), max_layers, n_threads)
        .map_err(PyValueError::new_err)?;
    hosted_summary_to_pydict(py, rep)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (gguf_path, max_layers=None))]
fn py_audit_mlgru_ptq_base3_and_sparse<'py>(
    py: Python<'py>,
    gguf_path: String,
    max_layers: Option<usize>,
) -> PyResult<Bound<'py, PyDict>> {
    let a = mlgru_host::audit_gguf_ptq_base3_and_sparse(std::path::Path::new(&gguf_path), max_layers)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("n_layers", a.n_layers)?;
    d.set_item("uniform_1stage_cos_sim", a.uniform_1stage_cos_sim)?;
    d.set_item("per_row_opt_1stage_cos_sim", a.per_row_opt_1stage_cos_sim)?;
    d.set_item("residual_2stage_cos_sim", a.residual_2stage_cos_sim)?;
    d.set_item("packed_2bit_bytes", a.packed_2bit_bytes)?;
    d.set_item("packed_base3_bytes", a.packed_base3_bytes)?;
    d.set_item("base3_savings_vs_2bit_pct", a.base3_savings_vs_2bit_pct)?;
    d.set_item("base3_compression_vs_bf16", a.base3_compression_vs_bf16)?;
    d.set_item("csr_sparse_bytes_at_75pct", a.csr_sparse_bytes_at_75pct)?;
    d.set_item("ctz_sparse_vs_dense_err", a.ctz_sparse_vs_dense_err)?;
    d.set_item("base3_vs_ref_err", a.base3_vs_ref_err)?;
    d.set_item("avx2_i8_vpmaddubsw_us", a.avx2_i8_vpmaddubsw_us)?;
    d.set_item("packed_2bit_avx2_us", a.packed_2bit_avx2_us)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_plan_ngl_layer_split<'py>(
    py: Python<'py>,
    model_name: String,
    num_hidden_layers: usize,
    hidden_size: usize,
    intermediate_size: usize,
    vocab_size: usize,
    bits_per_weight: f64,
    vram_budget_mib: f64,
    ram_budget_mib: f64,
    runtime_overhead_mib: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let p = mlgru_host::plan_ngl_layer_split(
        &model_name,
        num_hidden_layers,
        hidden_size,
        intermediate_size,
        vocab_size,
        bits_per_weight,
        vram_budget_mib,
        ram_budget_mib,
        runtime_overhead_mib,
    );
    let d = PyDict::new(py);
    d.set_item("model_name", p.model_name)?;
    d.set_item("num_hidden_layers", p.num_hidden_layers)?;
    d.set_item("ngl_gpu_layers", p.ngl_gpu_layers)?;
    d.set_item("cpu_layers", p.cpu_layers)?;
    d.set_item("gpu_vram_used_mib", p.gpu_vram_used_mib)?;
    d.set_item("cpu_ram_used_mib", p.cpu_ram_used_mib)?;
    d.set_item("per_block_mib", p.per_block_mib)?;
    d.set_item("embed_mib", p.embed_mib)?;
    d.set_item("fits_100pct_in_vram", p.fits_100pct_in_vram)?;
    d.set_item("works_on_host", p.works_on_host)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (gguf_path, n_gpu_layers, use_base3_cpu=true, n_threads=16))]
fn py_host_gguf_hybrid_ngl<'py>(
    py: Python<'py>,
    gguf_path: String,
    n_gpu_layers: usize,
    use_base3_cpu: bool,
    n_threads: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let r = mlgru_host::host_gguf_hybrid_ngl(
        std::path::Path::new(&gguf_path),
        n_gpu_layers,
        use_base3_cpu,
        n_threads,
    )
    .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("num_hidden_layers", r.num_hidden_layers)?;
    d.set_item("ngl_gpu_layers", r.ngl_gpu_layers)?;
    d.set_item("gpu_tensors", r.gpu_tensors)?;
    d.set_item("cpu_tensors", r.cpu_tensors)?;
    d.set_item("gpu_2bit_bytes", r.gpu_2bit_bytes)?;
    d.set_item("cpu_packed_bytes", r.cpu_packed_bytes)?;
    d.set_item("boundary_activation_bytes", r.boundary_activation_bytes)?;
    d.set_item("cpu_uses_base3", r.cpu_uses_base3)?;
    d.set_item("steady_state_tok_per_s", r.steady_state_tok_per_s)?;
    d.set_item("max_abs_err_vs_ref", r.max_abs_err_vs_ref)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_quantum_gravity_sufficiency<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::evaluate_quantum_gravity_sufficiency_audit()
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("planck_length_m", rep.planck_length_m)?;
    d.set_item("planck_mass_kg", rep.planck_mass_kg)?;
    d.set_item("planck_mass_gev", rep.planck_mass_gev)?;
    d.set_item("planck_time_s", rep.planck_time_s)?;
    d.set_item("mercury_gr_precession_arcsec_per_cy", rep.mercury_gr_precession_arcsec_per_cy)?;
    d.set_item("solar_gr_deflection_arcsec", rep.solar_gr_deflection_arcsec)?;
    d.set_item("graviton_compton_wavelength_lower_m", rep.graviton_compton_wavelength_lower_m)?;
    d.set_item("donoghue_one_loop_coeff", rep.donoghue_one_loop_coeff)?;
    d.set_item("donoghue_to_plancherel_ratio", rep.donoghue_to_plancherel_ratio)?;
    d.set_item("goroff_sagnotti_rational", rep.goroff_sagnotti_rational)?;
    d.set_item("goroff_sagnotti_loop_prefactor", rep.goroff_sagnotti_loop_prefactor)?;
    d.set_item("model15_envelope_near_pole_7_99", rep.model15_envelope_near_pole_7_99)?;
    d.set_item("model17_uv_at_0", rep.model17_uv_at_0)?;
    d.set_item("model17_uv_at_1", rep.model17_uv_at_1)?;
    d.set_item("model17_uv_at_8", rep.model17_uv_at_8)?;
    d.set_item("model17_uv_at_100", rep.model17_uv_at_100)?;
    d.set_item("model17_uv_uniform_ceiling_c2_1", rep.model17_uv_uniform_ceiling_c2_1)?;
    d.set_item("model17_finite_diff_slope_at_0", rep.model17_finite_diff_slope_at_0)?;
    d.set_item("solar_bh_entropy_dimless", rep.solar_bh_entropy_dimless)?;
    d.set_item("solar_bh_hawking_temp_k", rep.solar_bh_hawking_temp_k)?;
    d.set_item("solar_bh_first_law_rel_err", rep.solar_bh_first_law_rel_err)?;
    d.set_item("solar_bh_plucker_cells_d2", rep.solar_bh_plucker_cells_d2)?;
    d.set_item("m87_bh_entropy_dimless", rep.m87_bh_entropy_dimless)?;
    d.set_item("m87_bh_hawking_temp_k", rep.m87_bh_hawking_temp_k)?;
    d.set_item("page_fraction_photons_gravitons", rep.page_fraction_photons_gravitons)?;
    d.set_item("page_fraction_ideal_reversible", rep.page_fraction_ideal_reversible)?;
    d.set_item("hayward_lapse_at_origin", rep.hayward_lapse_at_origin)?;
    d.set_item("hayward_lapse_at_1lp_rs10lp", rep.hayward_lapse_at_1lp_rs10lp)?;
    d.set_item("schwarzschild_lapse_at_1lp_rs10lp", rep.schwarzschild_lapse_at_1lp_rs10lp)?;
    d.set_item("hayward_origin_kretschmann_lp4", rep.hayward_origin_kretschmann_lp4)?;
    d.set_item("bmv_phase_rad", rep.bmv_phase_rad)?;
    d.set_item("bmv_concurrence_val", rep.bmv_concurrence_val)?;
    d.set_item("sato_bogoliubov_p_at_1", rep.sato_bogoliubov_p_at_1)?;
    d.set_item("sato_bogoliubov_h2_at_1", rep.sato_bogoliubov_h2_at_1)?;
    d.set_item("sato_bogoliubov_h2_at_0_7", rep.sato_bogoliubov_h2_at_0_7)?;
    d.set_item("sato_gr24_rank2_entropy_ceiling", rep.sato_gr24_rank2_entropy_ceiling)?;
    d.set_item("sato_als_rank10_entropy_ceiling", rep.sato_als_rank10_entropy_ceiling)?;
    d.set_item("sato_page_threshold_2ln10", rep.sato_page_threshold_2ln10)?;
    d.set_item("sato_schwinger_cocycle_shift", rep.sato_schwinger_cocycle_shift)?;
    d.set_item("sato_invariant_dim", rep.sato_invariant_dim)?;
    d.set_item("sato_segal_wilson_det_vs_tau_err", rep.sato_segal_wilson_det_vs_tau_err)?;
    d.set_item("current_model_count", rep.current_model_count)?;
    d.set_item("current_sufficient_count", rep.current_sufficient_count)?;
    d.set_item("max_current_score", rep.max_current_score)?;

    let py_models = PyList::empty(py);
    for row in &rep.models {
        let md = PyDict::new(py);
        md.set_item("model_name", &row.model_name)?;
        md.set_item("tier", &row.tier)?;
        md.set_item("criteria", row.criteria.to_vec())?;
        md.set_item("score", row.score)?;
        md.set_item("is_sufficient", row.is_sufficient)?;
        py_models.append(md)?;
    }
    d.set_item("models", py_models)?;

    let t17 = PyDict::new(py);
    t17.set_item("model_name", &rep.conditional_target_model17.model_name)?;
    t17.set_item("tier", &rep.conditional_target_model17.tier)?;
    t17.set_item("criteria", rep.conditional_target_model17.criteria.to_vec())?;
    t17.set_item("score", rep.conditional_target_model17.score)?;
    t17.set_item("is_sufficient", rep.conditional_target_model17.is_sufficient)?;
    d.set_item("conditional_target_model17", t17)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng1_eng2<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::evaluate_qg_eng1_eng2_audit().map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("model17a_mercury_arcsec_per_cy", rep.model17a_mercury_arcsec_per_cy)?;
    d.set_item("model17a_mercury_donoghue_rel_shift", rep.model17a_mercury_donoghue_rel_shift)?;
    d.set_item("model17a_solar_deflection_arcsec", rep.model17a_solar_deflection_arcsec)?;
    d.set_item("donoghue_1loop_at_mercury", rep.donoghue_1loop_at_mercury)?;
    d.set_item("classical_1pn_at_mercury", rep.classical_1pn_at_mercury)?;
    d.set_item("donoghue_to_1pn_ratio_at_mercury", rep.donoghue_to_1pn_ratio_at_mercury)?;
    d.set_item("model17_peak_alpha_c2_1", rep.model17_peak_alpha_c2_1)?;
    d.set_item("model17_peak_value_c2_1", rep.model17_peak_value_c2_1)?;
    d.set_item("model17_peak_closed_form_err", rep.model17_peak_closed_form_err)?;
    d.set_item("model17_peak_deriv_fd", rep.model17_peak_deriv_fd)?;
    d.set_item("reuter_b1", rep.reuter_b1)?;
    d.set_item("reuter_b2", rep.reuter_b2)?;
    d.set_item("reuter_g_star", rep.reuter_g_star)?;
    d.set_item("reuter_eta_at_g_star", rep.reuter_eta_at_g_star)?;
    d.set_item("reuter_beta_at_g_star", rep.reuter_beta_at_g_star)?;
    d.set_item("as_g_ratio_at_1_mp", rep.as_g_ratio_at_1_mp)?;
    d.set_item("as_g_ratio_at_10_mp", rep.as_g_ratio_at_10_mp)?;
    d.set_item("as_dimensionless_g_at_10_mp", rep.as_dimensionless_g_at_10_mp)?;
    d.set_item("as_uv_ceiling_1_over_omega", rep.as_uv_ceiling_1_over_omega)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng3_eng4<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::evaluate_qg_eng3_eng4_audit().map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("gamma_bi_j_half_d2_meissner", rep.gamma_bi_j_half_d2_meissner)?;
    d.set_item("gamma_bi_j_one_d3", rep.gamma_bi_j_one_d3)?;
    d.set_item("holonomy_trace_gauge_err", rep.holonomy_trace_gauge_err)?;
    d.set_item("sato_fd_max_err", rep.sato_fd_max_err)?;
    d.set_item("sato_hs_thermal_norm_sq_exact", rep.sato_hs_thermal_norm_sq_exact)?;
    d.set_item("sato_hs_thermal_norm_sq_trunc64", rep.sato_hs_thermal_norm_sq_trunc64)?;
    d.set_item("solar_bh_area_over_lp2", rep.solar_bh_area_over_lp2)?;
    d.set_item("solar_bh_log_correction_nats", rep.solar_bh_log_correction_nats)?;
    d.set_item("solar_bh_log_rel_fraction", rep.solar_bh_log_rel_fraction)?;
    d.set_item("page_u_turn", rep.page_u_turn)?;
    d.set_item("page_entropy_at_0", rep.page_entropy_at_0)?;
    d.set_item("page_entropy_at_u_turn", rep.page_entropy_at_u_turn)?;
    d.set_item("page_entropy_at_1", rep.page_entropy_at_1)?;
    d.set_item("page_peak_closed_form_err", rep.page_peak_closed_form_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng5<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::evaluate_qg_eng5_audit().map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("hayward_r_s_crit_lp", rep.hayward_r_s_crit_lp)?;
    d.set_item("hayward_r_ext_lp", rep.hayward_r_ext_lp)?;
    d.set_item("hayward_extremal_lapse", rep.hayward_extremal_lapse)?;
    d.set_item("hayward_extremal_deriv", rep.hayward_extremal_deriv)?;
    d.set_item("hayward_sub_extremal_min_lapse", rep.hayward_sub_extremal_min_lapse)?;
    d.set_item("hayward_super_r_minus_lp", rep.hayward_super_r_minus_lp)?;
    d.set_item("hayward_super_r_plus_lp", rep.hayward_super_r_plus_lp)?;
    d.set_item("hayward_super_kappa_minus", rep.hayward_super_kappa_minus)?;
    d.set_item("hayward_super_kappa_plus", rep.hayward_super_kappa_plus)?;
    d.set_item("hayward_poisson_israel_kappa_ratio", rep.hayward_poisson_israel_kappa_ratio)?;
    d.set_item("bmv_4branch_net_phase_rad", rep.bmv_4branch_net_phase_rad)?;
    d.set_item("bmv_4branch_concurrence", rep.bmv_4branch_concurrence)?;
    d.set_item("bmv_4branch_reduced_purity", rep.bmv_4branch_reduced_purity)?;
    d.set_item("bmv_purity_identity_err", rep.bmv_purity_identity_err)?;
    d.set_item("bmv_witness_v1_ideal", rep.bmv_witness_v1_ideal)?;
    d.set_item("bmv_witness_v0_9", rep.bmv_witness_v0_9)?;
    d.set_item("bmv_witness_classical_locc", rep.bmv_witness_classical_locc)?;
    d.set_item("bohm_naive_scalar_nodal_blowup_rho1e6", rep.bohm_naive_scalar_nodal_blowup_rho1e6)?;
    d.set_item("bohm_kahler_regularized_at_node", rep.bohm_kahler_regularized_at_node)?;
    d.set_item("bohm_kahler_regularized_at_w1", rep.bohm_kahler_regularized_at_w1)?;
    d.set_item("bohm_qfim_energy_at_zero_density", rep.bohm_qfim_energy_at_zero_density)?;
    d.set_item("bohm_dual_schubert_saddle_cushion", rep.bohm_dual_schubert_saddle_cushion)?;
    d.set_item("bohm_sk_evanescent_speed_sq_at_0", rep.bohm_sk_evanescent_speed_sq_at_0)?;
    d.set_item("bohm_sk_evanescent_speed_err", rep.bohm_sk_evanescent_speed_err)?;
    d.set_item("bohm_stalled_dwell_energy_v1e2", rep.bohm_stalled_dwell_energy_v1e2)?;
    d.set_item("bohm_regularized_dwell_energy_v2", rep.bohm_regularized_dwell_energy_v2)?;
    d.set_item("hayward_origin_denom_r_s2_l1", rep.hayward_origin_denom_r_s2_l1)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng5_collapse_pde_and_operator_bmv<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::evaluate_qg_eng5_collapse_pde_and_operator_bmv()
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("vaidya_continuity_max_rel_err", rep.vaidya_continuity_max_rel_err)?;
    d.set_item("vaidya_hayward_origin_density_max_err", rep.vaidya_hayward_origin_density_max_err)?;
    d.set_item("hayward_poisson_israel_final_mass_ratio", rep.hayward_poisson_israel_final_mass_ratio)?;
    d.set_item("inner_extremal_kappa_minus", rep.inner_extremal_kappa_minus)?;
    d.set_item("inner_extremal_kappa_plus", rep.inner_extremal_kappa_plus)?;
    d.set_item("inner_extremal_kappa_ratio", rep.inner_extremal_kappa_ratio)?;
    d.set_item("inner_extremal_origin_lapse", rep.inner_extremal_origin_lapse)?;
    d.set_item("inner_extremal_origin_deriv", rep.inner_extremal_origin_deriv)?;
    d.set_item("inner_extremal_origin_kretschmann", rep.inner_extremal_origin_kretschmann)?;
    d.set_item(
        "inner_extremal_poisson_israel_final_mass_ratio",
        rep.inner_extremal_poisson_israel_final_mass_ratio,
    )?;
    d.set_item("bmv_op_4x4_trace", rep.bmv_op_4x4_trace)?;
    d.set_item("bmv_op_4x4_purity", rep.bmv_op_4x4_purity)?;
    d.set_item("bmv_op_4x4_lambda_plus", rep.bmv_op_4x4_lambda_plus)?;
    d.set_item("bmv_op_4x4_lambda_minus", rep.bmv_op_4x4_lambda_minus)?;
    d.set_item("bmv_op_4x4_von_neumann_entropy_bits", rep.bmv_op_4x4_von_neumann_entropy_bits)?;
    d.set_item("bmv_op_4x4_concurrence", rep.bmv_op_4x4_concurrence)?;
    d.set_item("bmv_op_concurrence_analytic_err", rep.bmv_op_concurrence_analytic_err)?;
    d.set_item("bmv_op_donoghue_1loop_rel_phase_shift", rep.bmv_op_donoghue_1loop_rel_phase_shift)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_ingest_experimental_qg_datasets<'py>(
    py: Python<'py>,
    data_dir: String,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::ingest_experimental_qg_datasets(&data_dir)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("alpha_g_table1_bias_points", rep.alpha_g_table1_bias_points)?;
    d.set_item("alpha_g_total_trials", rep.alpha_g_total_trials)?;
    d.set_item("alpha_g_zero_bias_p_down_empirical", rep.alpha_g_zero_bias_p_down_empirical)?;
    d.set_item("alpha_g_empirical_best_fit_a_over_g0", rep.alpha_g_empirical_best_fit_a_over_g0)?;
    d.set_item("alpha_g_empirical_best_fit_sigma_b", rep.alpha_g_empirical_best_fit_sigma_b)?;
    d.set_item("alpha_g_table1_rmse_normal_1g", rep.alpha_g_table1_rmse_normal_1g)?;
    d.set_item("alpha_g_table1_rmse_zero_0g", rep.alpha_g_table1_rmse_zero_0g)?;
    d.set_item("alpha_g_table1_rmse_repulsive_neg1g", rep.alpha_g_table1_rmse_repulsive_neg1g)?;
    d.set_item("lvk_gwtc5_log10b_scalar_vs_tensor", rep.lvk_gwtc5_log10b_scalar_vs_tensor)?;
    d.set_item("lvk_gwtc5_log10b_scalar_err", rep.lvk_gwtc5_log10b_scalar_err)?;
    d.set_item("lvk_gwtc5_log10b_vector_vs_tensor", rep.lvk_gwtc5_log10b_vector_vs_tensor)?;
    d.set_item("lvk_gwtc5_log10b_vector_err", rep.lvk_gwtc5_log10b_vector_err)?;
    d.set_item("lvk_gwtc5_log10b_vs_vs_tensor", rep.lvk_gwtc5_log10b_vs_vs_tensor)?;
    d.set_item("fuchs_2024_test_mass_kg", rep.fuchs_2024_test_mass_kg)?;
    d.set_item("fuchs_2024_signal_newtons", rep.fuchs_2024_signal_newtons)?;
    d.set_item("fuchs_2024_mass_gap_to_bmv", rep.fuchs_2024_mass_gap_to_bmv)?;
    d.set_item("alpha_g_sub_1pct_gate_closed", rep.alpha_g_sub_1pct_gate_closed)?;
    d.set_item("bmv_entanglement_gate_closed", rep.bmv_entanglement_gate_closed)?;
    d.set_item("crossed_laser_eta_act_gate_closed", rep.crossed_laser_eta_act_gate_closed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_sato_multipoint_nongaussian<'py>(
    py: Python<'py>,
    sigma: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (overlap_det, cat_occupation, cat_covariance, gaussian_ceiling_violated) =
        quantum_gravity::evaluate_sato_multipoint_nongaussian_audit(sigma);
    let d = PyDict::new(py);
    d.set_item("overlap_det", overlap_det)?;
    d.set_item("cat_occupation", cat_occupation)?;
    d.set_item("cat_covariance", cat_covariance)?;
    d.set_item("gaussian_ceiling_violated", gaussian_ceiling_violated)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_inner_extremal_aretakis<'py>(
    py: Python<'py>,
    r_minus: f64,
    r_plus: f64,
    phi_0: f64,
    d_phi_0: f64,
    v_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (f_at_rm, df_at_rm, f3_coeff_at_rm, d2_phi_growth, d3_phi_at_vmax) =
        quantum_gravity::evaluate_inner_extremal_aretakis_audit(r_minus, r_plus, phi_0, d_phi_0, v_max);
    let d = PyDict::new(py);
    d.set_item("f_at_rm", f_at_rm)?;
    d.set_item("df_at_rm", df_at_rm)?;
    d.set_item("f3_coeff_at_rm", f3_coeff_at_rm)?;
    d.set_item("d2_phi_growth", d2_phi_growth)?;
    d.set_item("d3_phi_at_vmax", d3_phi_at_vmax)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_horizonless_light_ring_echo<'py>(
    py: Python<'py>,
    r_s: f64,
    l_core: f64,
    n_grid: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let (f_min, light_ring_count, r_outer_lr, echo_delay_lcore) =
        quantum_gravity::evaluate_horizonless_light_ring_echo_audit(r_s, l_core, n_grid);
    let d = PyDict::new(py);
    d.set_item("f_min", f_min)?;
    d.set_item("light_ring_count", light_ring_count)?;
    d.set_item("r_outer_lr", r_outer_lr)?;
    d.set_item("echo_delay_lcore", echo_delay_lcore)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_goroff_sagnotti_2coupling_rg<'py>(
    py: Python<'py>,
    b1: f64,
    b2: f64,
    gamma_c3_coeff: f64,
    n_steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let (g_star, g_c3_star, g_at_mp, g_c3_at_mp, stays_positive) =
        quantum_gravity::evaluate_goroff_sagnotti_2coupling_rg_audit(b1, b2, gamma_c3_coeff, n_steps);
    let d = PyDict::new(py);
    d.set_item("g_star", g_star)?;
    d.set_item("g_c3_star", g_c3_star)?;
    d.set_item("g_at_mp", g_at_mp)?;
    d.set_item("g_c3_at_mp", g_c3_at_mp)?;
    d.set_item("stays_positive", stays_positive)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_open_gates_3coupling_nonspherical_lab<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (
        g_star_3,
        g_c3_star_3,
        custodial_scale_max,
        max_v_ell_at_rm,
        bmv_phase_rad,
        laser_deflection_rad,
        all_three_lab_gates_measured,
    ) = quantum_gravity::evaluate_qg_open_gates_3coupling_nonspherical_lab_audit();
    let d = PyDict::new(py);
    d.set_item("g_star_3", g_star_3)?;
    d.set_item("g_c3_star_3", g_c3_star_3)?;
    d.set_item("custodial_scale_max", custodial_scale_max)?;
    d.set_item("max_v_ell_at_rm", max_v_ell_at_rm)?;
    d.set_item("bmv_phase_rad", bmv_phase_rad)?;
    d.set_item("laser_deflection_rad", laser_deflection_rad)?;
    d.set_item(
        "all_three_lab_gates_measured",
        all_three_lab_gates_measured,
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_model17a_ghost_free_uv_and_dirac<'py>(
    py: Python<'py>,
    gamma: f64,
    alpha_chiral: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if !(gamma > 0.0) {
        return Err(PyValueError::new_err("require gamma > 0.0"));
    }
    let (min_form_factor_norm, peak_x3_exp, uv_integral_err, dirac_beta_tot, dirac_skew_err) =
        quantum_gravity::evaluate_model17a_ghost_free_uv_and_dirac_audit(gamma, alpha_chiral);
    let d = PyDict::new(py);
    d.set_item("min_form_factor_norm", min_form_factor_norm)?;
    d.set_item("peak_x3_exp", peak_x3_exp)?;
    d.set_item("uv_integral_err", uv_integral_err)?;
    d.set_item("dirac_beta_tot", dirac_beta_tot)?;
    d.set_item("dirac_skew_err", dirac_skew_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_model17b_custodial_mechanisms<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let (
        susy_shift_at_1e6,
        rg_gamma_crit,
        weak_qed_shift,
        strong_rg_shift,
        universal_birefringence,
    ) = quantum_gravity::evaluate_model17b_custodial_mechanisms_audit();
    let d = PyDict::new(py);
    d.set_item("susy_shift_at_1e6", susy_shift_at_1e6)?;
    d.set_item("rg_gamma_crit", rg_gamma_crit)?;
    d.set_item("weak_qed_shift", weak_qed_shift)?;
    d.set_item("strong_rg_shift", strong_rg_shift)?;
    d.set_item("universal_birefringence", universal_birefringence)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_model17a_brst_unitarity_and_optical<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (q_sq_norm, brst_gauge_inv_err, s_unitarity_err, optical_theorem_max_err, min_im_t_diag) =
        quantum_gravity::evaluate_model17a_brst_unitarity_and_optical_audit();
    let d = PyDict::new(py);
    d.set_item("q_sq_norm", q_sq_norm)?;
    d.set_item("brst_gauge_inv_err", brst_gauge_inv_err)?;
    d.set_item("s_unitarity_err", s_unitarity_err)?;
    d.set_item("optical_theorem_max_err", optical_theorem_max_err)?;
    d.set_item("min_im_t_diag", min_im_t_diag)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_model17b_superfluid_custodial_substrate<'py>(
    py: Python<'py>,
    g_coupling: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (locked_split, coupled_split, coupling_ratio, parity_asymmetry_err) =
        quantum_gravity::evaluate_model17b_superfluid_custodial_substrate_audit(g_coupling);
    let d = PyDict::new(py);
    d.set_item("locked_split", locked_split)?;
    d.set_item("coupled_split", coupled_split)?;
    d.set_item("coupling_ratio", coupling_ratio)?;
    d.set_item("parity_asymmetry_err", parity_asymmetry_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_3p1d_nonlinear_collapse_backreaction<'py>(
    py: Python<'py>,
    m0: f64,
    a_quad: f64,
    tau_q: f64,
    v_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (
        hayward_final_mass,
        ie_final_mass,
        ie_theoretical_ceiling,
        bondi_final_mass,
        bondi_monotone,
    ) = quantum_gravity::evaluate_3p1d_nonlinear_collapse_backreaction_audit(
        m0, a_quad, tau_q, v_max,
    );
    let d = PyDict::new(py);
    d.set_item("hayward_final_mass", hayward_final_mass)?;
    d.set_item("ie_final_mass", ie_final_mass)?;
    d.set_item("ie_theoretical_ceiling", ie_theoretical_ceiling)?;
    d.set_item("bondi_final_mass", bondi_final_mass)?;
    d.set_item("bondi_monotone", bondi_monotone)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_4d_wetterich_litim_frg<'py>(
    py: Python<'py>,
    k: f64,
    lam_star: f64,
    theta_rel: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (ir_gap_err, uv_decoupling_val, threshold_ratio, uv_contraction_factor) =
        quantum_gravity::evaluate_4d_wetterich_litim_frg_audit(k, lam_star, theta_rel);
    let d = PyDict::new(py);
    d.set_item("ir_gap_err", ir_gap_err)?;
    d.set_item("uv_decoupling_val", uv_decoupling_val)?;
    d.set_item("threshold_ratio", threshold_ratio)?;
    d.set_item("uv_contraction_factor", uv_contraction_factor)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_4d_os_reflection_and_continuum_limit<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (os_norm_sq, g_tau_05, g_tau_20, richardson_err, monotone_decay) =
        quantum_gravity::evaluate_4d_os_reflection_and_continuum_limit_audit();
    let d = PyDict::new(py);
    d.set_item("os_norm_sq", os_norm_sq)?;
    d.set_item("g_tau_05", g_tau_05)?;
    d.set_item("g_tau_20", g_tau_20)?;
    d.set_item("richardson_err", richardson_err)?;
    d.set_item("monotone_decay", monotone_decay)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_4d_euclidean_measure_ghp_minlos<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let (cyl_consistency_err, ghp_dewitt_eig, ghp_stabilized_w, minlos_z_j, minlos_even_err) =
        quantum_gravity::evaluate_4d_euclidean_measure_ghp_minlos_audit();
    let d = PyDict::new(py);
    d.set_item("cyl_consistency_err", cyl_consistency_err)?;
    d.set_item("ghp_dewitt_eig", ghp_dewitt_eig)?;
    d.set_item("ghp_stabilized_w", ghp_stabilized_w)?;
    d.set_item("minlos_z_j", minlos_z_j)?;
    d.set_item("minlos_even_err", minlos_even_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_4d_nongaussian_os_measure_u4<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let (u4_gaussian, u4_interacting, u4_3pt_zero, os_interacting_norm_sq) =
        quantum_gravity::evaluate_4d_nongaussian_os_measure_u4_audit();
    let d = PyDict::new(py);
    d.set_item("u4_gaussian", u4_gaussian)?;
    d.set_item("u4_interacting", u4_interacting)?;
    d.set_item("u4_3pt_zero", u4_3pt_zero)?;
    d.set_item("os_interacting_norm_sq", os_interacting_norm_sq)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_4d_continuum_quantum_dirac_hh<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let (max_skew_err, const_lapse_val, max_jacobi_err, sd_asd_anomaly_residual) =
        quantum_gravity::evaluate_4d_continuum_quantum_dirac_hh_audit();
    let d = PyDict::new(py);
    d.set_item("max_skew_err", max_skew_err)?;
    d.set_item("const_lapse_val", const_lapse_val)?;
    d.set_item("max_jacobi_err", max_jacobi_err)?;
    d.set_item("sd_asd_anomaly_residual", sd_asd_anomaly_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_sections_10_to_13<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::evaluate_qg_sections_10_to_13_audit();
    let d = PyDict::new(py);
    d.set_item("kerr_r_plus_a08_over_rs", rep.kerr_r_plus_a08_over_rs)?;
    d.set_item("kottler_sds_lapse_deficit", rep.kottler_sds_lapse_deficit)?;
    d.set_item("eht_shadow_bc_over_rs", rep.eht_shadow_bc_over_rs)?;
    d.set_item("hayward_first_law_entropy_rp10", rep.hayward_first_law_entropy_rp10)?;
    d.set_item("reuter_rg_entropy_rp10", rep.reuter_rg_entropy_rp10)?;
    d.set_item("wald_gb_shift_chi2", rep.wald_gb_shift_chi2)?;
    d.set_item("sato_4party_cross_cut_entropy", rep.sato_4party_cross_cut_entropy)?;
    d.set_item("sato_4party_tripartite_info_i3", rep.sato_4party_tripartite_info_i3)?;
    d.set_item("superluminal_vg_sq_at_half", rep.superluminal_vg_sq_at_half)?;
    d.set_item("subluminal_vg_sq_at_half", rep.subluminal_vg_sq_at_half)?;
    d.set_item("subluminal_turning_point_vg_sq", rep.subluminal_turning_point_vg_sq)?;
    d.set_item("lhaaso_linear_liv_ep", rep.lhaaso_linear_liv_ep)?;
    d.set_item("lhaaso_quadratic_liv_ep", rep.lhaaso_quadratic_liv_ep)?;
    d.set_item("slow_roll_ns_quasi_ds", rep.slow_roll_ns_quasi_ds)?;
    d.set_item("laniakea_h_loc_km_s_mpc", rep.laniakea_h_loc_km_s_mpc)?;
    d.set_item("kantowski_sachs_interior_lapse", rep.kantowski_sachs_interior_lapse)?;
    d.set_item("local_ds_core_lapse", rep.local_ds_core_lapse)?;
    d.set_item("hayward_minus_local_ds_core", rep.hayward_minus_local_ds_core)?;
    d.set_item("superfluid_sakharov_c_sf_match", rep.superfluid_sakharov_c_sf_match)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng7_frg_ladder_os_nontriviality_and_stelle_vs_nonlocal<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (
        frg_drift_6,
        frg_drift_8,
        os_cs_margin,
        u4_cont,
        nonlocal_l3_err,
        stelle_ghost_res,
    ) = quantum_gravity::evaluate_qg_eng7_frg_ladder_os_nontriviality_and_stelle_vs_nonlocal_audit(
    );
    let d = PyDict::new(py);
    d.set_item("frg_drift_6", frg_drift_6)?;
    d.set_item("frg_drift_8", frg_drift_8)?;
    d.set_item("os_cs_margin", os_cs_margin)?;
    d.set_item("u4_cont", u4_cont)?;
    d.set_item("nonlocal_l3_err", nonlocal_l3_err)?;
    d.set_item("stelle_ghost_res", stelle_ghost_res)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng8_holonomy_flux_dense_dirac_brst<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (weyl_comm_err, trace_inv_err, dirac_reg_err_1e4, krein_phys_norm_err, ir_lorentz_err) =
        quantum_gravity::evaluate_qg_eng8_holonomy_flux_dense_dirac_brst_audit();
    let d = PyDict::new(py);
    d.set_item("weyl_comm_err", weyl_comm_err)?;
    d.set_item("trace_inv_err", trace_inv_err)?;
    d.set_item("dirac_reg_err_1e4", dirac_reg_err_1e4)?;
    d.set_item("krein_phys_norm_err", krein_phys_norm_err)?;
    d.set_item("ir_lorentz_err", ir_lorentz_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng9_model17b_multiloop_ppn_nogo<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (
        two_loop_weak_shift,
        two_loop_strong_shift,
        ppn_alpha1,
        ppn_alpha2,
        nogo_splitting,
        model17a_independent_of_17b,
    ) = quantum_gravity::evaluate_qg_eng9_model17b_multiloop_ppn_nogo_audit();
    let d = PyDict::new(py);
    d.set_item("two_loop_weak_shift", two_loop_weak_shift)?;
    d.set_item("two_loop_strong_shift", two_loop_strong_shift)?;
    d.set_item("ppn_alpha1", ppn_alpha1)?;
    d.set_item("ppn_alpha2", ppn_alpha2)?;
    d.set_item("nogo_splitting", nogo_splitting)?;
    d.set_item("model17a_independent_of_17b", model17a_independent_of_17b)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng10_sato_kpoint_otoc_untuned_qes<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (k4_nongaussian_cov, otoc_t0, otoc_tstar, bi_match_err, qes_peak_err, hs_det_exp_ratio) =
        quantum_gravity::evaluate_qg_eng10_sato_kpoint_otoc_untuned_qes_audit();
    let d = PyDict::new(py);
    d.set_item("k4_nongaussian_cov", k4_nongaussian_cov)?;
    d.set_item("otoc_t0", otoc_t0)?;
    d.set_item("otoc_tstar", otoc_tstar)?;
    d.set_item("bi_match_err", bi_match_err)?;
    d.set_item("qes_peak_err", qes_peak_err)?;
    d.set_item("hs_det_exp_ratio", hs_det_exp_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng11_3p1d_bssn_aretakis_kerr_echo_qfim<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let e11 = quantum_gravity::evaluate_qg_eng11_3p1d_pde_evolution_audit();
    let d = PyDict::new(py);
    d.set_item("bssn_kret_max", e11.bssn_kret_max)?;
    d.set_item("bssn_min_lapse", e11.bssn_min_lapse)?;
    d.set_item("bssn_hamiltonian_l2", e11.bssn_hamiltonian_l2)?;
    d.set_item("bssn_hamiltonian_l2_coarse_13", e11.bssn_hamiltonian_l2_coarse_13)?;
    d.set_item("wave_pde_l2_err_13", e11.wave_pde_l2_err_13)?;
    d.set_item("wave_pde_l2_err_17", e11.wave_pde_l2_err_17)?;
    d.set_item("triaxial_energy_initial", e11.triaxial_energy_initial)?;
    d.set_item("triaxial_energy_final", e11.triaxial_energy_final)?;
    d.set_item("madelung_bohm_origin", e11.madelung_bohm_origin)?;
    d.set_item("live_3d_qfim_trace_max", e11.live_3d_qfim_trace_max)?;
    d.set_item("live_3d_qfim_fs_err", e11.live_3d_qfim_fs_err)?;
    d.set_item("aretakis_d3_decay_ratio", e11.aretakis_d3_decay_ratio)?;
    d.set_item("kerr_echo_delay", e11.kerr_echo_delay)?;
    d.set_item("min_kahler_denom", e11.min_kahler_denom)?;
    d.set_item("min_qfim_cushion", e11.min_qfim_cushion)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng12_lab_telemetry_forecasts_and_qgc05<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let (
        alpha_g_chi2_1g,
        bmv_mass_gap_ratio,
        bmv_vis_threshold,
        bec_th_k,
        bec_th_invariant_err,
        sbh_halving_ratio,
        all_three_lab_gates_measured,
    ) = quantum_gravity::evaluate_qg_eng12_lab_telemetry_forecasts_and_qgc05_audit();
    let d = PyDict::new(py);
    d.set_item("alpha_g_chi2_1g", alpha_g_chi2_1g)?;
    d.set_item("bmv_mass_gap_ratio", bmv_mass_gap_ratio)?;
    d.set_item("bmv_vis_threshold", bmv_vis_threshold)?;
    d.set_item("bec_th_k", bec_th_k)?;
    d.set_item("bec_th_invariant_err", bec_th_invariant_err)?;
    d.set_item("sbh_halving_ratio", sbh_halving_ratio)?;
    d.set_item("all_three_lab_gates_measured", all_three_lab_gates_measured)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_qg_eng13_promotion_protocol<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let (
        proto_17a_legacy_score,
        proto_17a_group_c,
        proto_17a_group_d,
        promoted_17a_legacy,
        promoted_17a_group_c,
        promoted_17a_group_d,
        conditional_17b_group_a,
        conditional_17b_legacy,
        bh_interior_gated_closed,
    ) = quantum_gravity::evaluate_qg_eng13_promotion_protocol_audit();
    let d = PyDict::new(py);
    d.set_item("proto_17a_legacy_score", proto_17a_legacy_score)?;
    d.set_item("proto_17a_group_c", proto_17a_group_c)?;
    d.set_item("proto_17a_group_d", proto_17a_group_d)?;
    d.set_item("promoted_17a_legacy", promoted_17a_legacy)?;
    d.set_item("promoted_17a_group_c", promoted_17a_group_c)?;
    d.set_item("promoted_17a_group_d", promoted_17a_group_d)?;
    d.set_item("conditional_17b_group_a", conditional_17b_group_a)?;
    d.set_item("conditional_17b_legacy", conditional_17b_legacy)?;
    d.set_item("bh_interior_gated_closed", bh_interior_gated_closed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_superradiance_and_zeldovich<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::evaluate_superradiance_and_zeldovich_audit();
    let d = PyDict::new(py);
    d.set_item("penrose_extremal_mirr_ratio", rep.penrose_extremal_mirr_ratio)?;
    d.set_item("penrose_max_rotational_efficiency", rep.penrose_max_rotational_efficiency)?;
    d.set_item("penrose_single_split_max_efficiency", rep.penrose_single_split_max_efficiency)?;
    d.set_item("zeldovich_superradiant_r2", rep.zeldovich_superradiant_r2)?;
    d.set_item("zeldovich_absorbed_energy", rep.zeldovich_absorbed_energy)?;
    d.set_item("zeldovich_absorbed_angmom", rep.zeldovich_absorbed_angmom)?;
    d.set_item("zeldovich_second_law_margin", rep.zeldovich_second_law_margin)?;
    d.set_item("braidotti_superradiant_r_ind", rep.braidotti_superradiant_r_ind)?;
    d.set_item("braidotti_subcritical_r_ind", rep.braidotti_subcritical_r_ind)?;
    d.set_item("vortex_ergoregion_area_n1", rep.vortex_ergoregion_area_n1)?;
    d.set_item("vortex_ergoregion_area_n2", rep.vortex_ergoregion_area_n2)?;
    d.set_item("bogoliubov_kmax", rep.bogoliubov_kmax)?;
    d.set_item("relativistic_kmax", rep.relativistic_kmax)?;
    d.set_item("wu_2026_kappa_c_hz_q40k", rep.wu_2026_kappa_c_hz_q40k)?;
    d.set_item("wu_2026_homogeneous_wth_hz", rep.wu_2026_homogeneous_wth_hz)?;
    d.set_item("wu_2026_cooperativity_at_wth", rep.wu_2026_cooperativity_at_wth)?;
    d.set_item("wu_2026_cooperativity_cw_w2_21", rep.wu_2026_cooperativity_cw_w2_21)?;
    d.set_item("wu_2026_freq_drag_ratio_q25400", rep.wu_2026_freq_drag_ratio_q25400)?;
    d.set_item("yang_2021_eod_sa", rep.yang_2021_eod_sa)?;
    d.set_item("yang_2021_eod_oa", rep.yang_2021_eod_oa)?;
    d.set_item("yang_2021_eod_ratio", rep.yang_2021_eod_ratio)?;
    d.set_item("yang_2021_t0_ns_n10_n0_1", rep.yang_2021_t0_ns_n10_n0_1)?;
    d.set_item("yang_2021_weak_field_oa_to_sa_ratio", rep.yang_2021_weak_field_oa_to_sa_ratio)?;
    d.set_item("gsa_half_bleach_alpha", rep.gsa_half_bleach_alpha)?;
    d.set_item("gsa_raw_sunlight_unbleached_fraction", rep.gsa_raw_sunlight_unbleached_fraction)?;
    d.set_item("bhl_mode_spacing_v1_cin0_5", rep.bhl_mode_spacing_v1_cin0_5)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (omega=0.05, v_flow=-1.0, c_out=1.5, c_in=0.5))]
fn py_solve_bec_step_horizon_smatrix<'py>(
    py: Python<'py>,
    omega: f64,
    v_flow: f64,
    c_out: f64,
    c_in: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::solve_bec_step_horizon_smatrix(omega, v_flow, c_out, c_in)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("omega", rep.omega)?;
    d.set_item("s_uu_sq", rep.s_uu_sq)?;
    d.set_item("s_uv_sq", rep.s_uv_sq)?;
    d.set_item("s_ud_sq", rep.s_ud_sq)?;
    d.set_item("pseudo_unitarity_max_err", rep.pseudo_unitarity_max_err)?;
    d.set_item("hawking_row_identity_err", rep.hawking_row_identity_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (g_coll=0.32, kappa_c=0.234, gamma_1=0.000037, gamma_phi=0.056, sigma_inhom=0.0, pump_w=0.05, n_sub=1, dt=0.05, n_steps_on=4000, n_steps_off=200))]
fn py_simulate_nv_superradiant_mean_field<'py>(
    py: Python<'py>,
    g_coll: f64,
    kappa_c: f64,
    gamma_1: f64,
    gamma_phi: f64,
    sigma_inhom: f64,
    pump_w: f64,
    n_sub: usize,
    dt: f64,
    n_steps_on: usize,
    n_steps_off: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::simulate_nv_superradiant_mean_field(
        g_coll, kappa_c, gamma_1, gamma_phi, sigma_inhom, pump_w, n_sub, dt, n_steps_on, n_steps_off,
    );
    let d = PyDict::new(py);
    d.set_item("final_cavity_amp", rep.final_cavity_amp)?;
    d.set_item("max_cavity_amp", rep.max_cavity_amp)?;
    d.set_item("min_late_cavity_amp", rep.min_late_cavity_amp)?;
    d.set_item("final_collective_sz", rep.final_collective_sz)?;
    d.set_item("post_switchoff_amp_ratio", rep.post_switchoff_amp_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n0=1.0, rho_eg=0.5, n_atoms=10.0, g_coupling=0.2, gamma_c=0.0, t_max=2.0, n_steps=400))]
fn py_simulate_superabsorption_reversal<'py>(
    py: Python<'py>,
    n0: f64,
    rho_eg: f64,
    n_atoms: f64,
    g_coupling: f64,
    gamma_c: f64,
    t_max: f64,
    n_steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::simulate_superabsorption_reversal(
        n0, rho_eg, n_atoms, g_coupling, gamma_c, t_max, n_steps,
    );
    let d = PyDict::new(py);
    d.set_item("initial_photons", rep.initial_photons)?;
    d.set_item("min_photons", rep.min_photons)?;
    d.set_item("t_min_numerical", rep.t_min_numerical)?;
    d.set_item("t_min_analytic", rep.t_min_analytic)?;
    d.set_item("final_photons_after_reemission", rep.final_photons_after_reemission)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n0=1.0, n_atoms=10.0, g_coupling=0.2, gamma_c=0.0, t_max=2.0, n_steps=800))]
fn py_simulate_superabsorption_dicke_nonlinear_reversal<'py>(
    py: Python<'py>,
    n0: f64,
    n_atoms: f64,
    g_coupling: f64,
    gamma_c: f64,
    t_max: f64,
    n_steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::simulate_superabsorption_dicke_nonlinear_reversal(
        n0, n_atoms, g_coupling, gamma_c, t_max, n_steps,
    );
    let d = PyDict::new(py);
    d.set_item("initial_photons", rep.initial_photons)?;
    d.set_item("min_photons", rep.min_photons)?;
    d.set_item("t_min_numerical", rep.t_min_numerical)?;
    d.set_item("final_photons", rep.final_photons)?;
    d.set_item(
        "max_excitation_conservation_err",
        rep.max_excitation_conservation_err,
    )?;
    d.set_item("max_bloch_length_err", rep.max_bloch_length_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (tau_p=1.0, eps_air=1.0, eps_r=0.0, eps_i=0.1))]
fn py_simulate_grassmannian_maxwell_bloch_sit_and_enz<'py>(
    py: Python<'py>,
    tau_p: f64,
    eps_air: f64,
    eps_r: f64,
    eps_i: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::simulate_grassmannian_maxwell_bloch_sit_and_enz(
        tau_p, eps_air, eps_r, eps_i,
    );
    let d = PyDict::new(py);
    d.set_item("sit_pulse_area_rad", rep.sit_pulse_area_rad)?;
    d.set_item("sit_peak_inversion_w", rep.sit_peak_inversion_w)?;
    d.set_item("sit_final_inversion_w", rep.sit_final_inversion_w)?;
    d.set_item("bloch_norm_max_err", rep.bloch_norm_max_err)?;
    d.set_item("bloch_sphere_qfim", rep.bloch_sphere_qfim)?;
    d.set_item("bloch_sphere_fubini_study", rep.bloch_sphere_fubini_study)?;
    d.set_item("enz_rabi_boost_factor", rep.enz_rabi_boost_factor)?;
    d.set_item("spatial_mb_superradiant_peak_field", rep.spatial_mb_superradiant_peak_field)?;
    d.set_item("spatial_mb_final_mean_inversion", rep.spatial_mb_final_mean_inversion)?;
    d.set_item("spatial_mb_energy_balance_rel_err", rep.spatial_mb_energy_balance_rel_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_shg_opa_iodine_lhat_heatpump<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = superradiance::evaluate_shg_opa_iodine_lhat_heatpump_audit();
    let d = PyDict::new(py);
    d.set_item("squeezed_coupling_boost_r1", rep.squeezed_coupling_boost_r1)?;
    d.set_item(
        "squeezed_superabsorption_time_ratio_r1",
        rep.squeezed_superabsorption_time_ratio_r1,
    )?;
    d.set_item("lhat_v1_multiplex", rep.lhat_v1_multiplex)?;
    d.set_item("lhat_v2_multiplex", rep.lhat_v2_multiplex)?;
    d.set_item("lhat_v2_raw_tb", rep.lhat_v2_raw_tb)?;
    d.set_item("lhat_v2_usable_tb", rep.lhat_v2_usable_tb)?;
    d.set_item("lhat_v2_shg_opa_recovery_ratio", rep.lhat_v2_shg_opa_recovery_ratio)?;
    d.set_item(
        "iodine_shelved_retention_fraction",
        rep.iodine_shelved_retention_fraction,
    )?;
    d.set_item(
        "unshelved_optical_retention_fraction",
        rep.unshelved_optical_retention_fraction,
    )?;
    d.set_item(
        "iodine_shelving_energy_balance_err",
        rep.iodine_shelving_energy_balance_err,
    )?;
    d.set_item("optical_qe_single_emitter", rep.optical_qe_single_emitter)?;
    d.set_item("optical_qe_superradiant_n20", rep.optical_qe_superradiant_n20)?;
    d.set_item(
        "anti_stokes_cop_single_emitter",
        rep.anti_stokes_cop_single_emitter,
    )?;
    d.set_item(
        "anti_stokes_cop_superradiant_n20",
        rep.anti_stokes_cop_superradiant_n20,
    )?;
    d.set_item("carnot_heating_cop_273_333", rep.carnot_heating_cop_273_333)?;
    d.set_item("carnot_cooling_cop_273_333", rep.carnot_cooling_cop_273_333)?;
    d.set_item("practical_heating_cop_273_333", rep.practical_heating_cop_273_333)?;
    d.set_item("cogen_total_heat_delivered_w", rep.cogen_total_heat_delivered_w)?;
    d.set_item("cogen_first_law_ceiling_w", rep.cogen_first_law_ceiling_w)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_time_crystals<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = time_crystals::evaluate_time_crystals_audit();
    let d = PyDict::new(py);
    d.set_item("segal_probe_cycle_fs", rep.segal_probe_cycle_fs)?;
    d.set_item("segal_modulator_to_cycle_ratio", rep.segal_modulator_to_cycle_ratio)?;
    d.set_item("segal_n1_cdo", rep.segal_n1_cdo)?;
    d.set_item("segal_n2_cdo", rep.segal_n2_cdo)?;
    d.set_item("segal_blue_shift_freq_ratio", rep.segal_blue_shift_freq_ratio)?;
    d.set_item("segal_su11_alpha", rep.segal_su11_alpha)?;
    d.set_item("segal_su11_beta", rep.segal_su11_beta)?;
    d.set_item("segal_su11_symplectic_err", rep.segal_su11_symplectic_err)?;
    d.set_item("segal_energy_amplification_ratio", rep.segal_energy_amplification_ratio)?;
    d.set_item("segal_rise_decay_8fs_to_40fs_ratio", rep.segal_rise_decay_8fs_to_40fs_ratio)?;
    d.set_item("ptc_quarter_wave_half_trace", rep.ptc_quarter_wave_half_trace)?;
    d.set_item("ptc_quarter_wave_floquet_gain_eig", rep.ptc_quarter_wave_floquet_gain_eig)?;
    d.set_item("vrc_band_edge_qfim_0_0", rep.vrc_band_edge_qfim_0_0)?;
    d.set_item("euler_gimbal_lock_det_pi_div_2", rep.euler_gimbal_lock_det_pi_div_2)?;
    d.set_item("cp1_bloch_norm_sq_circular", rep.cp1_bloch_norm_sq_circular)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n1=1.70, n2=1.05, tau_rise_cycles=0.15, n_grid=900))]
fn py_simulate_segal_2026_time_reflection_fdtd<'py>(
    py: Python<'py>,
    n1: f64,
    n2: f64,
    tau_rise_cycles: f64,
    n_grid: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = time_crystals::simulate_segal_2026_time_reflection_fdtd(
        n1, n2, tau_rise_cycles, n_grid,
    );
    let d = PyDict::new(py);
    d.set_item("n1", rep.n1)?;
    d.set_item("n2", rep.n2)?;
    d.set_item("tau_rise_cycles", rep.tau_rise_cycles)?;
    d.set_item("forward_energy", rep.forward_energy)?;
    d.set_item("backward_tr_energy", rep.backward_tr_energy)?;
    d.set_item("tr_to_forward_energy_ratio", rep.tr_to_forward_energy_ratio)?;
    d.set_item("total_energy_ratio", rep.total_energy_ratio)?;
    d.set_item("momentum_conservation_rel_err", rep.momentum_conservation_rel_err)?;
    d.set_item("forward_freq_ratio", rep.forward_freq_ratio)?;
    d.set_item("backward_freq_ratio", rep.backward_freq_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n1=1.70, n2=1.05))]
fn py_simulate_circular_polarization_time_vs_space<'py>(
    py: Python<'py>,
    n1: f64,
    n2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = time_crystals::simulate_circular_polarization_time_vs_space_reflection(n1, n2);
    let d = PyDict::new(py);
    d.set_item("incident_helicity", rep.incident_helicity)?;
    d.set_item("spatial_reflected_helicity", rep.spatial_reflected_helicity)?;
    d.set_item("temporal_reflected_helicity", rep.temporal_reflected_helicity)?;
    d.set_item(
        "temporal_retracted_handedness_preserved",
        rep.temporal_retracted_handedness_preserved,
    )?;
    d.set_item("cp1_bloch_norm_sq_err", rep.cp1_bloch_norm_sq_err)?;
    d.set_item("cp1_qfim_equals_4_gfs_err", rep.cp1_qfim_equals_4_gfs_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n1=1.70, n2=1.05, n_k_samples=200, n_periods=12))]
fn py_simulate_ptc_floquet_k_gap<'py>(
    py: Python<'py>,
    n1: f64,
    n2: f64,
    n_k_samples: usize,
    n_periods: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = time_crystals::simulate_ptc_floquet_k_gap(n1, n2, n_k_samples, n_periods);
    let d = PyDict::new(py);
    d.set_item("det_monodromy_max_err", rep.det_monodromy_max_err)?;
    d.set_item("k_gap_sample_count", rep.k_gap_sample_count)?;
    d.set_item("total_k_samples", rep.total_k_samples)?;
    d.set_item("max_abs_half_trace", rep.max_abs_half_trace)?;
    d.set_item("max_floquet_gain_per_period", rep.max_floquet_gain_per_period)?;
    d.set_item("quarter_wave_subharmonic_flip_err", rep.quarter_wave_subharmonic_flip_err)?;
    d.set_item("multi_period_saturated_peak", rep.multi_period_saturated_peak)?;
    d.set_item("vrc_band_edge_qfim", rep.vrc_band_edge_qfim)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (mu_ctc=1.0, g_sat=2.0, eps_imperfection=0.08, n_dtc_periods=20))]
fn py_simulate_ctc_and_dtc_cp1_dynamics<'py>(
    py: Python<'py>,
    mu_ctc: f64,
    g_sat: f64,
    eps_imperfection: f64,
    n_dtc_periods: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = time_crystals::simulate_ctc_and_dtc_cp1_dynamics(
        mu_ctc, g_sat, eps_imperfection, n_dtc_periods,
    );
    let d = PyDict::new(py);
    d.set_item("ctc_limit_cycle_radius", rep.ctc_limit_cycle_radius)?;
    d.set_item("ctc_analytic_radius", rep.ctc_analytic_radius)?;
    d.set_item("ctc_radius_err", rep.ctc_radius_err)?;
    d.set_item("dtc_odd_period_inversion_w", rep.dtc_odd_period_inversion_w)?;
    d.set_item("dtc_even_period_recovery_w", rep.dtc_even_period_recovery_w)?;
    d.set_item("dtc_max_bloch_norm_err", rep.dtc_max_bloch_norm_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_carbon_qc_tc<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = carbon_qc_tc::evaluate_carbon_qc_tc_audit();
    let d = PyDict::new(py);
    d.set_item("rgo_polycbd_f_enz", rep.rgo_polycbd_f_enz)?;
    d.set_item("rgo_polycbd_gte_phase_boost", rep.rgo_polycbd_gte_phase_boost)?;
    d.set_item("rgo_acnt_reset_ns", rep.rgo_acnt_reset_ns)?;
    d.set_item("rgo_polycbd_ptc_n1", rep.rgo_polycbd_ptc_n1)?;
    d.set_item("rgo_polycbd_ptc_n2", rep.rgo_polycbd_ptc_n2)?;
    d.set_item("rgo_polycbd_blue_shift_ratio", rep.rgo_polycbd_blue_shift_ratio)?;
    d.set_item("rgo_polycbd_su11_symplectic_err", rep.rgo_polycbd_su11_symplectic_err)?;
    d.set_item("rgo_polycbd_virtual_pair_density", rep.rgo_polycbd_virtual_pair_density)?;
    d.set_item("rgo_polycbd_ptc_half_trace", rep.rgo_polycbd_ptc_half_trace)?;
    d.set_item("rgo_polycbd_floquet_growth_log", rep.rgo_polycbd_floquet_growth_log)?;
    d.set_item("lcs_sted_linewidth_nm", rep.lcs_sted_linewidth_nm)?;
    d.set_item("rtg_bandwidth_mev", rep.rtg_bandwidth_mev)?;
    d.set_item("rpg_bandwidth_mev", rep.rpg_bandwidth_mev)?;
    d.set_item("rtg_van_hove_exp", rep.rtg_van_hove_exp)?;
    d.set_item("rpg_van_hove_exp", rep.rpg_van_hove_exp)?;
    d.set_item("flat_band_geom_stiffness_t0", rep.flat_band_geom_stiffness_t0)?;
    d.set_item("semi_dirac_klein_ratio_kl10", rep.semi_dirac_klein_ratio_kl10)?;
    d.set_item("gddf_rel_magneto_elastic_sq", rep.gddf_rel_magneto_elastic_sq)?;
    d.set_item("gddf_tic_ybco_quench_margin", rep.gddf_tic_ybco_quench_margin)?;
    d.set_item("gddf_supersolid_second_sound_sq", rep.gddf_supersolid_second_sound_sq)?;
    d.set_item("pet_shock_threshold_gpa", rep.pet_shock_threshold_gpa)?;
    d.set_item("methane_teal_carbon_net_cost", rep.methane_teal_carbon_net_cost)?;
    d.set_item("co2_scrubbing_net_cost_70pct", rep.co2_scrubbing_net_cost_70pct)?;
    d.set_item("ox_scnt_butt_reflectance", rep.ox_scnt_butt_reflectance)?;
    d.set_item("pcqd_purcell_lifetime_ns", rep.pcqd_purcell_lifetime_ns)?;
    d.set_item("vacnt_kapitza_reset_ps", rep.vacnt_kapitza_reset_ps)?;
    d.set_item("lhat_v2_capacity_tb", rep.lhat_v2_capacity_tb)?;
    d.set_item("lhat_v2_shg_opa_recovery_ratio", rep.lhat_v2_shg_opa_recovery_ratio)?;
    d.set_item("superradiant_anti_stokes_cop", rep.superradiant_anti_stokes_cop)?;
    d.set_item("super_hpbh_practical_cop", rep.super_hpbh_practical_cop)?;
    d.set_item("qci_ncm_destructive_exclusion_prob", rep.qci_ncm_destructive_exclusion_prob)?;
    d.set_item("qci_g_ncm_flop_speedup", rep.qci_g_ncm_flop_speedup)?;
    d.set_item("qci_ncm_oam_mbr_xsum_steps", rep.qci_ncm_oam_mbr_xsum_steps)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (f1=0.005, f2=0.020, l_ind1=2.0, l_ind2=1.0, floquet_drive_period_ns=10.0))]
fn py_simulate_rgo_polycbd_ptc_and_rtg_dtc<'py>(
    py: Python<'py>,
    f1: f64,
    f2: f64,
    l_ind1: f64,
    l_ind2: f64,
    floquet_drive_period_ns: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = carbon_qc_tc::simulate_rgo_polycbd_ptc_and_rtg_floquet_dtc(
        f1, f2, l_ind1, l_ind2, floquet_drive_period_ns,
    );
    let d = PyDict::new(py);
    d.set_item("ptc_k_gap_count", rep.ptc_k_gap_count)?;
    d.set_item("ptc_max_gain_per_period", rep.ptc_max_gain_per_period)?;
    d.set_item("ptc_det_max_err", rep.ptc_det_max_err)?;
    d.set_item("ptc_energy_injection_ratio", rep.ptc_energy_injection_ratio)?;
    d.set_item("lk_floquet_half_trace", rep.lk_floquet_half_trace)?;
    d.set_item("lk_floquet_gain_eig", rep.lk_floquet_gain_eig)?;
    d.set_item("dtc_odd_inversion_w", rep.dtc_odd_inversion_w)?;
    d.set_item("dtc_even_recovery_w", rep.dtc_even_recovery_w)?;
    d.set_item("dtc_bloch_norm_max_err", rep.dtc_bloch_norm_max_err)?;
    d.set_item("thermal_margin_ns", rep.thermal_margin_ns)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (m_num=30.0, r_sq_opa=0.6931471805599453, r_sq_abs=1.0, amp_a=0.75, amp_b=0.75, alpha_c=0.5, v_c=2.0, alpha_f=-0.25, v_f=4.0))]
fn py_simulate_lhat_v2_and_qci_ncm_mbr<'py>(
    py: Python<'py>,
    m_num: f64,
    r_sq_opa: f64,
    r_sq_abs: f64,
    amp_a: f64,
    amp_b: f64,
    alpha_c: f64,
    v_c: f64,
    alpha_f: f64,
    v_f: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let sim = carbon_qc_tc::simulate_lhat_v2_shg_opa_and_qci_ncm_oam_mbr(
        m_num, r_sq_opa, r_sq_abs, amp_a, amp_b, alpha_c, v_c, alpha_f, v_f,
    );
    let d = PyDict::new(py);
    d.set_item("lhat_v2_raw_tb", sim.lhat_v2_raw_tb)?;
    d.set_item("lhat_v2_usable_tb", sim.lhat_v2_usable_tb)?;
    d.set_item(
        "unamplified_60layer_efficiency",
        sim.unamplified_60layer_efficiency,
    )?;
    d.set_item(
        "shg_opa_recovered_efficiency",
        sim.shg_opa_recovered_efficiency,
    )?;
    d.set_item(
        "squeezed_capture_time_ratio",
        sim.squeezed_capture_time_ratio,
    )?;
    d.set_item("vrc_destructive_min_prob", sim.vrc_destructive_min_prob)?;
    d.set_item("vrc_constructive_max_prob", sim.vrc_constructive_max_prob)?;
    d.set_item("vrc_pi_avg_prob_err", sim.vrc_pi_avg_prob_err)?;
    d.set_item("steered_two_scale_residual", sim.steered_two_scale_residual)?;
    d.set_item("xsum_mbr_speedup", sim.xsum_mbr_speedup)?;
    d.set_item("wmt14_mbr_speedup", sim.wmt14_mbr_speedup)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_lhat_v3_v4_capacity_and_opa<'py>(
    py: Python<'py>,
    c_base: f64,
    m_depth: f64,
    m_0: f64,
    rho_comp: f64,
    s_sparse: f64,
    r1: f64,
    r2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let cap_tb = lhat::lhat_generation_capacity_tb(c_base, m_depth, m_0);
    let eff_bf16_tb = lhat::lhat_effective_bf16_capacity_tb(cap_tb, rho_comp, s_sparse);
    let opa_gain = lhat::lhat_cascaded_shg_opa_gain(r1, r2);
    let d = PyDict::new(py);
    d.set_item("capacity_tb", cap_tb)?;
    d.set_item("effective_bf16_tb", eff_bf16_tb)?;
    d.set_item("cascaded_opa_gain", opa_gain)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_photonic_spiking_soliton_bus_metrics<'py>(
    py: Python<'py>,
    alpha_ns: f64,
    q0: f64,
    i_pulse: f64,
    i_sat: f64,
    g_pos: f64,
    g_ndr: f64,
    r_amorph: f64,
    r_cryst: f64,
    n_emit: f64,
    p_single: f64,
    bw_thz: f64,
    ch_spacing_ghz: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let d = PyDict::new(py);
    d.set_item(
        "sa_transmission",
        lhat::photonic_sa_transmission(alpha_ns, q0, i_pulse, i_sat),
    )?;
    d.set_item(
        "rtd_ndr_conductance",
        lhat::rtd_ndr_effective_conductance(g_pos, g_ndr),
    )?;
    d.set_item(
        "pcm_contrast_ratio",
        lhat::pcm_synaptic_contrast_ratio(r_amorph, r_cryst),
    )?;
    d.set_item(
        "dicke_spike_power",
        lhat::dicke_superradiant_spike_power(n_emit, p_single),
    )?;
    d.set_item(
        "wdm_channels",
        lhat::supercontinuum_wdm_channels(bw_thz, ch_spacing_ghz),
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_spiking_brain_ncm_energy_and_qfim_step<'py>(
    py: Python<'py>,
    s_spike: f64,
    k_levels: f64,
    l_tokens: f64,
    m_chips_ratio: f64,
    eta: f64,
    grad: f64,
    g_fs: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let d = PyDict::new(py);
    d.set_item(
        "active_fraction",
        lhat::spiking_brain_active_fraction(s_spike),
    )?;
    d.set_item(
        "seq_energy_ratio",
        lhat::qci_ncm_neuromorphic_seq_energy_ratio(k_levels, l_tokens, m_chips_ratio),
    )?;
    d.set_item(
        "qfim_step",
        lhat::qfim_weighted_steering_step(eta, grad, g_fs),
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_lhat_v5_classical_and_all_optical_lif<'py>(
    py: Python<'py>,
    c: bool,
    a: bool,
    b: bool,
    cin: bool,
    v_prev: f64,
    f_leak: f64,
    i_in: f64,
    v_th: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let fredkin_out = lhat::fredkin_map(c, a, b);
    let (sum, carry) = lhat::soliton_full_adder(a, b, cin);
    let (v_next, spiked) = lhat::all_optical_lif_step(v_prev, f_leak, i_in, v_th);
    let v5_cap_tb = lhat::lhat_generation_capacity_tb(480.0, 480.0, 30.0);
    let v5_eff_bf16_tb = lhat::lhat_effective_bf16_capacity_tb(v5_cap_tb, 10.0, 0.6915);
    let d = PyDict::new(py);
    d.set_item("fredkin_out", fredkin_out)?;
    d.set_item("adder_sum", sum)?;
    d.set_item("adder_carry", carry)?;
    d.set_item("lif_v_next", v_next)?;
    d.set_item("lif_spiked", spiked)?;
    d.set_item("lhat_v5_usable_tb", v5_cap_tb)?;
    d.set_item("lhat_v5_effective_bf16_tb", v5_eff_bf16_tb)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (w1=1.0, w2=1.0, theta1=std::f64::consts::FRAC_PI_3, r1=4.0, theta2=0.0, r2=5.0))]
fn py_audit_fresnel_kirchhoff_huygens_steiner<'py>(
    py: Python<'py>,
    w1: f64,
    w2: f64,
    theta1: f64,
    r1: f64,
    theta2: f64,
    r2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let k1 = double_slit::fresnel_kirchhoff_obliquity(theta1);
    let k2 = double_slit::fresnel_kirchhoff_obliquity(theta2);
    let (d_fk, v_fk) =
        double_slit::fresnel_kirchhoff_huygens_steiner_correction(w1, w2, theta1, r1, theta2, r2);
    let d = PyDict::new(py);
    d.set_item("k1", k1)?;
    d.set_item("k2", k2)?;
    d.set_item("d_bary_fk", d_fk)?;
    d.set_item("visibility_fk", v_fk)?;
    d.set_item("pythagorean_err", (d_fk * d_fk + v_fk * v_fk - 1.0).abs())?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (x, psi_re_batch, psi_im_batch, v_bg, c_s, n_grid=160, eps=2e-2))]
fn py_boffetta_osborne_zs_extract(
    py: Python<'_>,
    x: Vec<f64>,
    psi_re_batch: Vec<Vec<f64>>,
    psi_im_batch: Vec<Vec<f64>>,
    v_bg: f64,
    c_s: f64,
    n_grid: usize,
    eps: f64,
) -> PyResult<Vec<Vec<f64>>> {
    use rayon::prelude::*;
    if psi_re_batch.len() != psi_im_batch.len() {
        return Err(PyValueError::new_err(
            "psi_re_batch and psi_im_batch must have equal length",
        ));
    }
    let results = py.detach(|| {
        psi_re_batch
            .par_iter()
            .zip(psi_im_batch.par_iter())
            .map(|(re_row, im_row)| {
                let psi: Vec<superradiance::C64> = re_row
                    .iter()
                    .zip(im_row.iter())
                    .map(|(&r, &i)| superradiance::C64::new(r, i))
                    .collect();
                superradiance::extract_zs_solitons_one_snapshot(&x, &psi, v_bg, c_s, n_grid, eps)
            })
            .collect()
    });
    Ok(results)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_nuclear_fusion<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = nuclear_fusion::audit_nuclear_fusion();
    let plk = nuclear_fusion::audit_plucker_advantage_and_lawson();
    let d = PyDict::new(py);
    d.set_item("higgs_vev_gev", rep.higgs_vev_gev)?;
    d.set_item("weak_amp_diff", rep.weak_amp_diff)?;
    d.set_item("dt_neutron_energy_mev", rep.dt_neutron_energy_mev)?;
    d.set_item("frc_avg_beta_xs05", rep.frc_avg_beta_xs05)?;
    d.set_item("fe16n2_bias_energy_savings_15t", rep.fe16n2_bias_energy_savings_15t)?;
    d.set_item("unzoned_tbr", rep.unzoned_tbr)?;
    d.set_item("zoned_tbr", rep.zoned_tbr)?;
    d.set_item("dt_reactivity_15kev_m3_s", plk.dt_reactivity_15kev_m3_s)?;
    d.set_item("dhe3_reactivity_60kev_m3_s", plk.dhe3_reactivity_60kev_m3_s)?;
    d.set_item("dt_lawson_triple_15kev_kev_s_m3", plk.dt_lawson_triple_15kev_kev_s_m3)?;
    d.set_item("coherent_klein_residual", plk.coherent_klein_residual)?;
    d.set_item("sl2_gauge_invariance_err", plk.sl2_gauge_invariance_err)?;
    d.set_item("disrupted_rank4_klein_residual", plk.disrupted_rank4_klein_residual)?;
    d.set_item("cfl_free_plucker_speedup_64x64x1000", plk.cfl_free_plucker_speedup_64x64x1000)?;
    d.set_item("cauchy_binet_unzoned_det", plk.cauchy_binet_unzoned_det)?;
    d.set_item("cauchy_binet_zoned_det", plk.cauchy_binet_zoned_det)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_extended_fusion_levers<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = nuclear_fusion::audit_extended_fusion_levers();
    let d = PyDict::new(py);
    d.set_item("num_extended_cycles", rep.num_extended_cycles)?;
    d.set_item("cat_d_net_q_mev", rep.cat_d_net_q_mev)?;
    d.set_item("p_li6_catalytic_net_q_mev", rep.p_li6_catalytic_net_q_mev)?;
    d.set_item("spin_polarized_dt_lawson_15kev", rep.spin_polarized_dt_lawson_15kev)?;
    d.set_item("unpolarized_dt_lawson_15kev", rep.unpolarized_dt_lawson_15kev)?;
    d.set_item("muon_cf_energy_per_muon_mev", rep.muon_cf_energy_per_muon_mev)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_discover_and_score_fusion_loops<'py>(
    py: Python<'py>,
    max_total_steps: u32,
    profile_name: &str,
) -> PyResult<Bound<'py, PyList>> {
    let profile = match profile_name {
        "aneutronic" => nuclear_fusion::PROFILE_ANEUTRONIC_STRICT,
        "low_barrier" => nuclear_fusion::PROFILE_NEAR_TERM_LOW_BARRIER,
        _ => nuclear_fusion::PROFILE_FRC_DIRECT_RECOVERY,
    };
    let loops = nuclear_fusion::discover_and_score_fusion_loops(max_total_steps, profile);
    let list = PyList::empty(py);
    for lp in loops {
        let d = PyDict::new(py);
        let rc: Vec<(String, u32)> = lp
            .reaction_counts
            .into_iter()
            .map(|(n, c)| (n.to_string(), c))
            .collect();
        d.set_item("reaction_counts", rc)?;
        d.set_item("total_steps", lp.total_steps)?;
        d.set_item("q_net_mev", lp.q_net_mev)?;
        d.set_item("q_specific_mev_per_nucleon", lp.q_specific_mev_per_nucleon)?;
        d.set_item("fn_effective", lp.fn_effective)?;
        d.set_item("e_g_max_kev", lp.e_g_max_kev)?;
        d.set_item("z_eff_max", lp.z_eff_max)?;
        d.set_item("is_exact_catalytic", lp.is_exact_catalytic)?;
        d.set_item("score", lp.score)?;
        d.set_item("tbr_required", lp.tbr_required)?;
        d.set_item("breeder_compatibility", lp.breeder_compatibility)?;
        d.set_item("recommended_breeder_mode", lp.recommended_breeder_mode)?;
        d.set_item("breeder_compatible_score", lp.breeder_compatible_score)?;
        list.append(d)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_cascaded_recovery_loop<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = nuclear_fusion::audit_cascaded_recovery_loop();
    let d = PyDict::new(py);
    d.set_item("core_charged_power_mw", rep.core_charged_power_mw)?;
    d.set_item("stage1_inductive_mw", rep.stage1_inductive_mw)?;
    d.set_item("stage2_alphavoltaic_mw", rep.stage2_alphavoltaic_mw)?;
    d.set_item("stage3_sco2_brayton_mw", rep.stage3_sco2_brayton_mw)?;
    d.set_item("rejected_waste_heat_mw", rep.rejected_waste_heat_mw)?;
    d.set_item("total_cascaded_efficiency", rep.total_cascaded_efficiency)?;
    d.set_item("sco2_carnot_ceiling", rep.sco2_carnot_ceiling)?;
    d.set_item("sco2_mass_flow_kg_s", rep.sco2_mass_flow_kg_s)?;
    d.set_item("tight_ripple_capacitance_f", rep.tight_ripple_capacitance_f)?;
    d.set_item("tight_ripple_bank_mass_kg", rep.tight_ripple_bank_mass_kg)?;
    d.set_item("wide_swing_capacitance_f", rep.wide_swing_capacitance_f)?;
    d.set_item("wide_swing_bank_mass_kg", rep.wide_swing_bank_mass_kg)?;
    d.set_item(
        "split_bus_mass_reduction_factor",
        rep.split_bus_mass_reduction_factor,
    )?;
    d.set_item("grid_net_power_mw", rep.grid_net_power_mw)?;
    d.set_item("grid_net_efficiency", rep.grid_net_efficiency)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_evaluate_fusion_literature_check_figures<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyList>> {
    let cfs = nuclear_fusion::evaluate_ten_literature_check_figures();
    let list = PyList::empty(py);
    for cf in cfs {
        let d = PyDict::new(py);
        d.set_item("id", cf.id)?;
        d.set_item("name", cf.name)?;
        d.set_item("reference", cf.reference)?;
        d.set_item("computed_value", cf.computed_value)?;
        d.set_item("target_description", cf.target_description)?;
        d.set_item("passed", cf.passed)?;
        list.append(d)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_magnetics_and_metals<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = magnetics_and_metals::audit_magnetics_and_metals();
    let d = PyDict::new(py);
    d.set_item("fe2o3_carbothermic_crossover_k", rep.fe2o3_carbothermic_crossover_k)?;
    d.set_item("fe2o3_delta_g_800c_kj", rep.fe2o3_delta_g_800c_kj)?;
    d.set_item("hpr_h2_kg_per_t_fe", rep.hpr_h2_kg_per_t_fe)?;
    d.set_item("skin_depth_10khz_mm", rep.skin_depth_10khz_mm)?;
    d.set_item("skin_depth_100khz_mm", rep.skin_depth_100khz_mm)?;
    d.set_item("fe16n2_window_valid", rep.fe16n2_window_valid)?;
    d.set_item("halbach_dipole_r2_t", rep.halbach_dipole_r2_t)?;
    d.set_item("halbach_dipole_r3_t", rep.halbach_dipole_r3_t)?;
    d.set_item("halbach_quad_r2_t", rep.halbach_quad_r2_t)?;
    d.set_item("sendust_to_sisteel_loss_ratio", rep.sendust_to_sisteel_loss_ratio)?;
    d.set_item("power_electronics_chain_eff", rep.power_electronics_chain_eff)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_magnetics_dft_gddf_tem_qci_gxc<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = magnetics_and_metals::audit_magnetics_dft_gddf_tem_qci_gxc();
    let d = PyDict::new(py);
    d.set_item("qci_gxc_restored_barrier_kj", rep.qci_gxc_restored_barrier_kj)?;
    d.set_item("gtbc_tic_interlayer_ratio", rep.gtbc_tic_interlayer_ratio)?;
    d.set_item("halbach_nernst_field_v_m", rep.halbach_nernst_field_v_m)?;
    d.set_item("jt_quench_temp_drop_k", rep.jt_quench_temp_drop_k)?;
    d.set_item("onsager_peltier_v", rep.onsager_peltier_v)?;
    d.set_item("active_interface_flux_w_m2", rep.active_interface_flux_w_m2)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_simulate_reactor_cylinder_magnets_3d<'py>(
    py: Python<'py>,
    radius_m: f64,
    length_m: f64,
    n_rings: usize,
    n_azim: usize,
    p_order: usize,
    steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let free = vec![magnetics_and_metals::MagnetBody3D {
        id: 0,
        pos: [0.15 * radius_m, 0.05 * radius_m, 0.0],
        vel: [0.0, 0.0, 0.0],
        moment: [0.0, 100.0, 0.0],
        mass: 0.5,
        fixed_to_cylinder: false,
        sigma_par: 0.10,
        sigma_perp: 0.05,
    }];
    let mut field = magnetics_and_metals::ReactorCylinderMagnetField::build_halbach_cylinder_with_free(
        radius_m, length_m, n_rings, n_azim, p_order, 5000.0, free,
    );
    for _ in 0..steps {
        field.step_nbody(0.01, 0.02, 0.5);
    }
    let b_center = field.eval_magnetic_field_at([0.0, 0.0, 0.0], None);
    let free_after = field.bodies.last().unwrap();
    let d = PyDict::new(py);
    d.set_item("total_bodies", field.bodies.len())?;
    d.set_item("center_b_tesla", b_center)?;
    d.set_item("free_pos", free_after.pos)?;
    d.set_item("free_moment", free_after.moment)?;
    d.set_item(
        "splat_density_at_free",
        field.eval_normed_tensor_splat_density(free_after.pos),
    )?;
    d.set_item("usda_scene", field.export_usda_scene())?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_magnetics_maxwell_twistor_photoelectric<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = magnetics_and_metals::audit_magnetics_maxwell_twistor_and_photoelectric();
    let d = PyDict::new(py);
    d.set_item("halbach_lorentz_lagrange_inv", rep.halbach_lorentz_lagrange_inv)?;
    d.set_item("stress_energy_trace_4d", rep.stress_energy_trace_4d)?;
    d.set_item("slm_longitudinal_ez_v_m", rep.slm_longitudinal_ez_v_m)?;
    d.set_item("schottky_lowering_ev", rep.schottky_lowering_ev)?;
    d.set_item("keldysh_sq_vitrimer_heating", rep.keldysh_sq_vitrimer_heating)?;
    d.set_item("keldysh_sq_nlig_ablation", rep.keldysh_sq_nlig_ablation)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_simulate_welding_3d<'py>(
    py: Python<'py>,
    method: &str,
    model: &str,
    material: &str,
) -> PyResult<Bound<'py, PyDict>> {
    let m = match method {
        "stick" => welding_3d::WeldingMethod::TraditionalStickArc,
        "mig" => welding_3d::WeldingMethod::TraditionalMig,
        "vitrimer" => welding_3d::WeldingMethod::FusionInductionVitrimer,
        "al_sc" => welding_3d::WeldingMethod::FusionInductionAlScSplice,
        _ => welding_3d::WeldingMethod::FusionInductionFuseRingSteel,
    };
    let hm = match model {
        "fourier" => welding_3d::WeldHeatModel::ParabolicFourier,
        _ => welding_3d::WeldHeatModel::HyperbolicCattaneoGddfTem,
    };
    let mat = match material {
        "vitrimer" => welding_3d::WeldMaterialProps::d_vitrimer_cermet(),
        "al_sc" => welding_3d::WeldMaterialProps::al_sc_conductor(),
        _ => welding_3d::WeldMaterialProps::hadfield_steel(),
    };
    let rep = welding_3d::simulate_3d_welding_joint(m, hm, mat, 300.0);
    let d = PyDict::new(py);
    d.set_item("peak_seam_temp_k", rep.peak_seam_temp_k)?;
    d.set_item("weld_fusion_achieved", rep.weld_fusion_achieved)?;
    d.set_item("haz_half_width_mm", rep.haz_half_width_mm)?;
    d.set_item("seam_kapitza_drop_k", rep.seam_kapitza_drop_k)?;
    d.set_item("cattaneo_wave_speed_m_s", rep.cattaneo_wave_speed_m_s)?;
    d.set_item("grid_peak_temp_k", rep.grid_peak_temp_k)?;
    d.set_item("total_splat_energy_j", rep.total_splat_energy_j)?;
    d.set_item("usda_scene", rep.usda_scene)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_simulate_coupled_thermo_magnetic_reactor<'py>(
    py: Python<'py>,
    splat_delta_t_k: f64,
    steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let free = vec![magnetics_and_metals::MagnetBody3D {
        id: 0,
        pos: [0.1, 0.0, 0.0],
        vel: [0.0, 0.0, 0.0],
        moment: [0.0, 100.0, 0.0],
        mass: 0.5,
        fixed_to_cylinder: false,
        sigma_par: 0.08,
        sigma_perp: 0.04,
    }];
    let field = magnetics_and_metals::ReactorCylinderMagnetField::build_halbach_cylinder_with_free(
        1.0, 0.8, 2, 8, 1, 5000.0, free,
    );
    let target_pos = field.bodies[0].pos;
    let mat = welding_3d::WeldMaterialProps::d_vitrimer_cermet();
    let rho_cv = mat.density_kg_m3 * mat.specific_heat_j_kg_k;
    let sig0 = 0.015_f64;
    let norm_vol = (2.0 * std::f64::consts::PI).powf(1.5) * sig0.powi(3);
    let mut sim = welding_3d::CoupledThermoMagneticReactorSim::new(
        field,
        vec![welding_3d::ThermalGaussianSplat3D {
            pos: target_pos,
            sigma0: [sig0, sig0, sig0],
            thermal_energy_j: splat_delta_t_k * rho_cv * norm_vol,
            injection_time_s: 0.0,
        }],
        mat,
        welding_3d::WeldHeatModel::HyperbolicCattaneoGddfTem,
        300.0,
        [0.0, 0.0, 3.0],
    );
    let mut rep = sim.step_coupled(0.01, 0.01, 5.0);
    for _ in 1..steps.max(1) {
        rep = sim.step_coupled(0.01, 0.01, 5.0);
    }
    let d = PyDict::new(py);
    d.set_item("sim_time_s", rep.sim_time_s)?;
    d.set_item("max_magnet_temp_k", rep.max_magnet_temp_k)?;
    d.set_item("vitrimer_unlocked_count", rep.vitrimer_unlocked_count)?;
    d.set_item("decomposed_magnet_count", rep.decomposed_magnet_count)?;
    d.set_item("center_b_tesla", rep.center_b_tesla)?;
    d.set_item("total_magnetic_moment_sum", rep.total_magnetic_moment_sum)?;
    d.set_item("usda_scene", rep.usda_scene)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_simulate_wakefield_reactor<'py>(
    py: Python<'py>,
    ne_cm3: f64,
    a0: f64,
    lambda_laser_um: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = wakefield_reactor::simulate_wakefield_reactor_audit(ne_cm3, a0, lambda_laser_um);
    let d = PyDict::new(py);
    d.set_item("tajima_dawson_e0_gv_m", rep.tajima_dawson_e0_gv_m)?;
    d.set_item("lu_blowout_radius_um", rep.lu_blowout_radius_um)?;
    d.set_item("esarey_dephasing_length_mm", rep.esarey_dephasing_length_mm)?;
    d.set_item("rk4_peak_wake_e_over_e0", rep.rk4_peak_wake_e_over_e0)?;
    d.set_item("boris_pure_b_gamma_drift", rep.boris_pure_b_gamma_drift)?;
    d.set_item("plucker_self_side", rep.plucker_self_side)?;
    d.set_item("plucker_skew_closest_approach_m", rep.plucker_skew_closest_approach_m)?;
    d.set_item("splat_overlap_integral", rep.splat_overlap_integral)?;
    d.set_item("splat_collision_detected", rep.splat_collision_detected)?;
    d.set_item("wall_plug_efficiency", rep.wall_plug_efficiency)?;
    d.set_item("all_six_wkf_passed", rep.all_six_wkf_passed)?;
    d.set_item("usda_scene", rep.usda_scene)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_nonthermal_pb11_efficiency<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = wakefield_reactor::audit_nonthermal_pb11_efficiency_levers();
    let d = PyDict::new(py);
    d.set_item("z_eff_equimolar", rep.z_eff_equimolar)?;
    d.set_item("z_eff_proton_rich_020", rep.z_eff_proton_rich_020)?;
    d.set_item("ne_sq_reduction_factor", rep.ne_sq_reduction_factor)?;
    d.set_item("alpha_channeling_gain_30pct", rep.alpha_channeling_gain_30pct)?;
    d.set_item("q_req_steam_35pct", rep.q_req_steam_35pct)?;
    d.set_item("q_req_cascaded_8635pct", rep.q_req_cascaded_8635pct)?;
    d.set_item("q_req_reduction_ratio", rep.q_req_reduction_ratio)?;
    d.set_item("rider_drag_ratio_50kev_vs_10kev", rep.rider_drag_ratio_50kev_vs_10kev)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_run_wakefield_reactor_3d_sim<'py>(
    py: Python<'py>,
    cylinder_radius_m: f64,
    ne_cm3: f64,
    e_wake_z_v_m: f64,
    n_particles: usize,
    steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let mut sim = wakefield_reactor::WakefieldReactorSim3D::new(
        cylinder_radius_m,
        ne_cm3,
        e_wake_z_v_m,
        n_particles,
    );
    for s in 0..steps {
        sim.step(1e-11, (s as f64) * 1e-11);
    }
    let d = PyDict::new(py);
    d.set_item("n_particles", sim.particles.len())?;
    d.set_item("wall_hits", sim.wall_hits)?;
    d.set_item("wall_thermal_splats", sim.wall_thermal_splats.len())?;
    d.set_item("cumulative_pb11_yield_proxy", sim.cumulative_pb11_yield_proxy)?;
    d.set_item("cumulative_betatron_power_w", sim.cumulative_betatron_power_w)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_run_fusion_reactor_3d_sim<'py>(
    py: Python<'py>,
    topology: &str,
    fuel_mode: &str,
    r_wall_m: f64,
    l_wall_m: f64,
    b0_t: f64,
    n_ions: usize,
    n_neutrons: usize,
    steps: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let topo = match topology.to_ascii_lowercase().as_str() {
        "frc" | "frc-cylinder" => fusion_reactor_3d::FusionReactorTopology::FrcCylinder,
        "tokamak" | "tokamak-torus" => fusion_reactor_3d::FusionReactorTopology::TokamakTorus,
        "mirror" | "magnetic-mirror" => fusion_reactor_3d::FusionReactorTopology::MagneticMirror,
        _ => {
            return Err(PyValueError::new_err(format!(
                "unknown topology '{topology}': expected frc, tokamak, or mirror"
            )));
        }
    };
    let fuel = match fuel_mode.to_ascii_lowercase().as_str() {
        "dt" | "d-t" => fusion_reactor_3d::FusionFuelMode::DT,
        "dhe3" | "d-he3" => fusion_reactor_3d::FusionFuelMode::DHe3,
        "pb11" | "p-b11" => fusion_reactor_3d::FusionFuelMode::PB11,
        "catd" | "cat-d" => fusion_reactor_3d::FusionFuelMode::CatD,
        _ => {
            return Err(PyValueError::new_err(format!(
                "unknown fuel_mode '{fuel_mode}': expected D-T, D-He3, p-B11, or Cat-D"
            )));
        }
    };
    let mut sim = fusion_reactor_3d::FusionReactorSim3D::new(
        topo, fuel, r_wall_m, l_wall_m, b0_t, n_ions, n_neutrons,
    );
    for s in 0..steps {
        sim.step(1.0e-9, (s as f64) * 1.0e-9);
    }
    let rep = sim.report();
    let d = PyDict::new(py);
    d.set_item("topology", rep.topology)?;
    d.set_item("fuel_mode", rep.fuel_mode)?;
    d.set_item("steps_completed", rep.steps_completed)?;
    d.set_item("confined_particles", rep.confined_particles)?;
    d.set_item("wall_hits", rep.wall_hits)?;
    d.set_item("plasmoid_overlap_integral", rep.plasmoid_overlap_integral)?;
    d.set_item("fusion_power_mw", rep.fusion_power_mw)?;
    d.set_item("neutron_wall_loading_mw_m2", rep.neutron_wall_loading_mw_m2)?;
    d.set_item("net_electric_mw", rep.net_electric_mw)?;
    d.set_item("q_engineering", rep.q_engineering)?;
    d.set_item("zone1_tritium_bred_count", rep.zone1_tritium_bred_count)?;
    d.set_item("zone2_b10_shielded_count", rep.zone2_b10_shielded_count)?;
    d.set_item("wall_thermal_splat_count", rep.wall_thermal_splat_count)?;
    d.set_item("hills_vortex_field_reversal_err", rep.hills_vortex_field_reversal_err)?;
    d.set_item("gamow_subbarrier_osmotic_speed_m_s", rep.gamow_subbarrier_osmotic_speed_m_s)?;
    d.set_item("spin_polarized_plucker_compression", rep.spin_polarized_plucker_compression)?;
    d.set_item("kahler_regularized_trough_vel_m_s", rep.kahler_regularized_trough_vel_m_s)?;
    d.set_item("usda_scene", rep.usda_scene)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_quantum_trajectories_fusion_wakefield<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let a = fusion_reactor_3d::audit_quantum_trajectories_fusion_wakefield();
    let d = PyDict::new(py);
    d.set_item("qtf01_gamow_osmotic_speed_m_s", a.qtf01_gamow_osmotic_speed_m_s)?;
    d.set_item("qtf01_mirror_speed_identity_err", a.qtf01_mirror_speed_identity_err)?;
    d.set_item("qtf02_homodyne_equator_kick_at_pi_2", a.qtf02_homodyne_equator_kick_at_pi_2)?;
    d.set_item("qtf02_homodyne_meridian_drift_z", a.qtf02_homodyne_meridian_drift_z)?;
    d.set_item("qtf02_plucker_compression_4_2", a.qtf02_plucker_compression_4_2)?;
    d.set_item("qtf03_kahler_reg_vel_bounded", a.qtf03_kahler_reg_vel_bounded)?;
    d.set_item("qtf03_three_channel_speed_sq", a.qtf03_three_channel_speed_sq)?;
    d.set_item("qtf04_enz_rise_compression", a.qtf04_enz_rise_compression)?;
    d.set_item("all_four_qtf_passed", a.all_four_qtf_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_triple_schubert_and_g_shp_osid<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let r = wakefield_reactor::audit_triple_schubert_and_g_shp_osid();
    let d = PyDict::new(py);
    d.set_item("fusion_9ch_closure_err", r.fusion_9ch_closure_err)?;
    d.set_item("wakefield_9ch_closure_err", r.wakefield_9ch_closure_err)?;
    d.set_item("n4_kdv_kp2_residual", r.n4_kdv_kp2_residual)?;
    d.set_item("n5_kdv_kp2_residual", r.n5_kdv_kp2_residual)?;
    d.set_item("gr36_web_kp2_residual", r.gr36_web_kp2_residual)?;
    d.set_item("verlet_peak_e", r.verlet_peak_e)?;
    d.set_item("verlet_hamiltonian_drift", r.verlet_hamiltonian_drift)?;
    d.set_item("rk4_over_verlet_eval_ratio", r.rk4_over_verlet_eval_ratio)?;
    d.set_item("verlet_longtime_h_drift_same_budget", r.verlet_longtime_h_drift_same_budget)?;
    d.set_item("rk4_longtime_h_drift_same_budget", r.rk4_longtime_h_drift_same_budget)?;
    d.set_item("qci_osid_kp2_recovery_err", r.qci_osid_kp2_recovery_err)?;
    d.set_item("qci_osid_nonlinear_kp2_recovery_err", r.qci_osid_nonlinear_kp2_recovery_err)?;
    d.set_item("lehmer_mpemba_step_gain", r.lehmer_mpemba_step_gain)?;
    d.set_item("all_checks_passed", r.all_checks_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n_steps=800, horizon=4.0))]
fn py_audit_nonlinear_yoshida_g_shp_osid<'py>(
    py: Python<'py>,
    n_steps: usize,
    horizon: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = wakefield_reactor::benchmark_nonlinear_yoshida_g_shp_osid(n_steps, horizon);
    let d = PyDict::new(py);
    d.set_item("n_steps", r.n_steps)?;
    d.set_item("horizon", r.horizon)?;
    d.set_item("rk4_evals", r.rk4_evals)?;
    d.set_item("verlet_evals", r.verlet_evals)?;
    d.set_item("yoshida4_evals", r.yoshida4_evals)?;
    d.set_item("rk4_over_yoshida4_eval_ratio", r.rk4_over_yoshida4_eval_ratio)?;
    d.set_item("rk4_h_drift", r.rk4_h_drift)?;
    d.set_item("verlet_h_drift", r.verlet_h_drift)?;
    d.set_item("yoshida4_h_drift", r.yoshida4_h_drift)?;
    d.set_item("rk4_osid_kp2_err", r.rk4_osid_kp2_err)?;
    d.set_item("verlet_osid_kp2_err", r.verlet_osid_kp2_err)?;
    d.set_item("yoshida4_osid_kp2_err", r.yoshida4_osid_kp2_err)?;
    d.set_item("yoshida4_eq_steps", r.yoshida4_eq_steps)?;
    d.set_item("yoshida4_eq_evals", r.yoshida4_eq_evals)?;
    d.set_item("yoshida4_eq_osid_kp2_err", r.yoshida4_eq_osid_kp2_err)?;
    d.set_item("equal_budget_rk4_h_drift", r.equal_budget_rk4_h_drift)?;
    d.set_item("equal_budget_yoshida4_h_drift", r.equal_budget_yoshida4_h_drift)?;
    d.set_item("damped_nl_cpqr_evals", r.damped_nl_cpqr_evals)?;
    d.set_item("damped_nl_cpqr_kp2_err", r.damped_nl_cpqr_kp2_err)?;
    d.set_item("damped_nl_cpqr_gamma_err", r.damped_nl_cpqr_gamma_err)?;
    d.set_item("damped_nl_cpqr_sigma_min", r.damped_nl_cpqr_sigma_min)?;
    d.set_item("rk4_time_us", r.rk4_time_us)?;
    d.set_item("verlet_time_us", r.verlet_time_us)?;
    d.set_item("yoshida4_time_us", r.yoshida4_time_us)?;
    d.set_item("all_checks_passed", r.all_checks_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (grid_sizes=vec![13, 17, 25, 33], n_steps=80, noise_levels=vec![0.0, 1e-4, 1e-3, 1e-2]))]
fn py_benchmark_3p1d_collapse_g_shp_osid<'py>(
    py: Python<'py>,
    grid_sizes: Vec<usize>,
    n_steps: usize,
    noise_levels: Vec<f64>,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = quantum_gravity::benchmark_g_shp_osid_3p1d_collapse(
        &grid_sizes,
        n_steps,
        &noise_levels,
    );
    let grid_list = PyList::empty(py);
    for row in &rep.grid_rows {
        let rd = PyDict::new(py);
        rd.set_item("grid_n", row.grid_n)?;
        rd.set_item("total_dof", row.total_dof)?;
        rd.set_item("rk4_stencil_evals", row.rk4_stencil_evals)?;
        rd.set_item("symp_stencil_evals", row.symp_stencil_evals)?;
        rd.set_item("splat_evals", row.splat_evals)?;
        rd.set_item("rk4_ms", row.rk4_ms)?;
        rd.set_item("symp_ms", row.symp_ms)?;
        rd.set_item("splat_ms", row.splat_ms)?;
        rd.set_item("symp_speedup_vs_rk4", row.symp_speedup_vs_rk4)?;
        rd.set_item("splat_speedup_vs_rk4", row.splat_speedup_vs_rk4)?;
        rd.set_item("rk4_wave_l2_err", row.rk4_wave_l2_err)?;
        rd.set_item("symp_wave_l2_err", row.symp_wave_l2_err)?;
        rd.set_item("splat_wave_l2_err", row.splat_wave_l2_err)?;
        rd.set_item("rk4_min_lapse", row.rk4_min_lapse)?;
        rd.set_item("symp_min_lapse", row.symp_min_lapse)?;
        rd.set_item("splat_nl_galerkin_evals", row.splat_nl_galerkin_evals)?;
        rd.set_item("splat_nl_galerkin_ms", row.splat_nl_galerkin_ms)?;
        rd.set_item(
            "splat_nl_galerkin_speedup_vs_rk4",
            row.splat_nl_galerkin_speedup_vs_rk4,
        )?;
        rd.set_item(
            "splat_nl_galerkin_rel_l2_err",
            row.splat_nl_galerkin_rel_l2_err,
        )?;
        grid_list.append(rd)?;
    }
    let noise_list = PyList::empty(py);
    for row in &rep.noise_rows {
        let nd = PyDict::new(py);
        nd.set_item("noise_sigma", row.noise_sigma)?;
        nd.set_item("osid_gamma_err", row.osid_gamma_err)?;
        nd.set_item("osid_lambda_err", row.osid_lambda_err)?;
        nd.set_item("osid_max_rel_err", row.osid_max_rel_err)?;
        nd.set_item("strong_fd_gamma_err", row.strong_fd_gamma_err)?;
        nd.set_item("strong_fd_lambda_err", row.strong_fd_lambda_err)?;
        nd.set_item("strong_fd_max_rel_err", row.strong_fd_max_rel_err)?;
        nd.set_item("osid_noise_advantage_ratio", row.osid_noise_advantage_ratio)?;
        nd.set_item("splat_osid_gamma_err", row.splat_osid_gamma_err)?;
        nd.set_item("splat_osid_lambda_err", row.splat_osid_lambda_err)?;
        nd.set_item("splat_osid_max_rel_err", row.splat_osid_max_rel_err)?;
        nd.set_item("splat_osid_advantage_ratio", row.splat_osid_advantage_ratio)?;
        noise_list.append(nd)?;
    }
    let d = PyDict::new(py);
    d.set_item("grid_rows", grid_list)?;
    d.set_item("noise_rows", noise_list)?;
    d.set_item("osid_solve_ms", rep.osid_solve_ms)?;
    d.set_item("osid_cpqr_sigma_min", rep.osid_cpqr_sigma_min)?;
    d.set_item("yoshida4_17_ms", rep.yoshida4_17_ms)?;
    d.set_item("yoshida4_17_speedup_vs_rk4", rep.yoshida4_17_speedup_vs_rk4)?;
    d.set_item("symp_17_plus_osid_ms", rep.symp_17_plus_osid_ms)?;
    d.set_item("sweep_25_rk4_17_ms", rep.sweep_25_rk4_17_ms)?;
    d.set_item("sweep_speedup_vs_25_rk4", rep.sweep_speedup_vs_25_rk4)?;
    d.set_item("landauer_heat_savings_factor", rep.landauer_heat_savings_factor)?;
    d.set_item("exp_bssn_large_dt_min_lapse", rep.exp_bssn_large_dt_min_lapse)?;
    d.set_item("explicit_rk_large_dt_min_lapse", rep.explicit_rk_large_dt_min_lapse)?;
    d.set_item("splat_osid_solve_ms", rep.splat_osid_solve_ms)?;
    d.set_item("splat_osid_cpqr_sigma_min", rep.splat_osid_cpqr_sigma_min)?;
    d.set_item("splat_osid_active_voxels", rep.splat_osid_active_voxels)?;
    d.set_item("splat_osid_total_voxels", rep.splat_osid_total_voxels)?;
    d.set_item("splat_osid_pruning_ratio", rep.splat_osid_pruning_ratio)?;
    d.set_item("splat_sweep_speedup_vs_25_rk4", rep.splat_sweep_speedup_vs_25_rk4)?;
    d.set_item("splat_core_bohm_q", rep.splat_core_bohm_q)?;
    d.set_item("splat_harm_bohm_q", rep.splat_harm_bohm_q)?;
    d.set_item("splat_split_weight_err", rep.splat_split_weight_err)?;
    d.set_item("splat_split_cov_det_ratio", rep.splat_split_cov_det_ratio)?;
    d.set_item("splat_ortho_2d_cov_det", rep.splat_ortho_2d_cov_det)?;
    d.set_item("splat_holographic_depth_ratio", rep.splat_holographic_depth_ratio)?;
    d.set_item(
        "splat_analytic_pde_l2_residual",
        rep.splat_analytic_pde_l2_residual,
    )?;
    d.set_item("all_checks_passed", rep.all_checks_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_benchmark_sato_kp2_akns_navier_stokes_yoshida<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = sato_ns_yoshida::benchmark_sato_kp2_akns_navier_stokes_yoshida();
    let sato_list = PyList::empty(py);
    for row in &rep.sato_rows {
        let rd = PyDict::new(py);
        rd.set_item("label", &row.label)?;
        rd.set_item("num_terms", row.num_terms)?;
        rd.set_item("grid_dof", row.grid_dof)?;
        rd.set_item("rk4_evals", row.rk4_evals)?;
        rd.set_item("sato_ms", row.sato_ms)?;
        rd.set_item("rk4_ms", row.rk4_ms)?;
        rd.set_item("speedup_vs_rk4", row.speedup_vs_rk4)?;
        rd.set_item("max_pde_residual", row.max_pde_residual)?;
        rd.set_item("far_field_residual", row.far_field_residual)?;
        sato_list.append(rd)?;
    }

    let ak = PyDict::new(py);
    ak.set_item("nx", rep.akns.nx)?;
    ak.set_item("n_steps", rep.akns.n_steps)?;
    ak.set_item("rk4_evals", rep.akns.rk4_evals)?;
    ak.set_item("yoshida4_evals", rep.akns.yoshida4_evals)?;
    ak.set_item("rk4_ms", rep.akns.rk4_ms)?;
    ak.set_item("yoshida4_ms", rep.akns.yoshida4_ms)?;
    ak.set_item("speedup_vs_rk4", rep.akns.speedup_vs_rk4)?;
    ak.set_item("rk4_l2_err", rep.akns.rk4_l2_err)?;
    ak.set_item("yoshida4_l2_err", rep.akns.yoshida4_l2_err)?;
    ak.set_item("rk4_mass_drift", rep.akns.rk4_mass_drift)?;
    ak.set_item("yoshida4_mass_drift", rep.akns.yoshida4_mass_drift)?;
    ak.set_item("cfl_rk4_blew_up", rep.akns.cfl_rk4_blew_up)?;
    ak.set_item("cfl_yoshida4_mass_drift", rep.akns.cfl_yoshida4_mass_drift)?;
    ak.set_item("cfl_yoshida4_l2_err", rep.akns.cfl_yoshida4_l2_err)?;
    ak.set_item("osid_noiseless_beta_err", rep.akns.osid_noiseless_beta_err)?;
    ak.set_item("osid_noiseless_g_err", rep.akns.osid_noiseless_g_err)?;
    ak.set_item("osid_noisy_beta_err", rep.akns.osid_noisy_beta_err)?;
    ak.set_item("osid_noisy_g_err", rep.akns.osid_noisy_g_err)?;
    ak.set_item("osid_strong_fd_noisy_err", rep.akns.osid_strong_fd_noisy_err)?;
    ak.set_item("osid_noise_advantage_ratio", rep.akns.osid_noise_advantage_ratio)?;

    let inc = PyDict::new(py);
    inc.set_item("grid_n", rep.incomp_2d.grid_n)?;
    inc.set_item("tg_rk2_l2_err", rep.incomp_2d.tg_rk2_l2_err)?;
    inc.set_item("tg_bateman_if4_l2_err", rep.incomp_2d.tg_bateman_if4_l2_err)?;
    inc.set_item("tg_accuracy_gain", rep.incomp_2d.tg_accuracy_gain)?;
    inc.set_item("tg_ch2_osmotic_energy", rep.incomp_2d.tg_ch2_osmotic_energy)?;
    inc.set_item("tg_qfim_fs_ratio_residual", rep.incomp_2d.tg_qfim_fs_ratio_residual)?;
    inc.set_item("stiff_rk2_blew_up", rep.incomp_2d.stiff_rk2_blew_up)?;
    inc.set_item("stiff_bateman_if4_energy", rep.incomp_2d.stiff_bateman_if4_energy)?;
    inc.set_item("stiff_bateman_if4_max_div", rep.incomp_2d.stiff_bateman_if4_max_div)?;
    inc.set_item("mm_bateman_if4_ms", rep.incomp_2d.mm_bateman_if4_ms)?;
    inc.set_item("mm_osid_solve_ms", rep.incomp_2d.mm_osid_solve_ms)?;
    inc.set_item("mm_osid_nu_err_noiseless", rep.incomp_2d.mm_osid_nu_err_noiseless)?;
    inc.set_item("mm_osid_nu_err_noisy", rep.incomp_2d.mm_osid_nu_err_noisy)?;
    inc.set_item("mm_strong_fd_nu_err_noisy", rep.incomp_2d.mm_strong_fd_nu_err_noisy)?;
    inc.set_item("mm_osid_noise_advantage", rep.incomp_2d.mm_osid_noise_advantage)?;

    let cmp = PyDict::new(py);
    cmp.set_item("n_cells", rep.comp_nsk_1d.n_cells)?;
    cmp.set_item("mass_drift", rep.comp_nsk_1d.mass_drift)?;
    cmp.set_item("momentum_drift", rep.comp_nsk_1d.momentum_drift)?;
    cmp.set_item("bd_identity_residual", rep.comp_nsk_1d.bd_identity_residual)?;
    cmp.set_item("osid_cs2_err_noiseless", rep.comp_nsk_1d.osid_cs2_err_noiseless)?;
    cmp.set_item("osid_kappa_err_noiseless", rep.comp_nsk_1d.osid_kappa_err_noiseless)?;
    cmp.set_item("osid_delta_err_noiseless", rep.comp_nsk_1d.osid_delta_err_noiseless)?;
    cmp.set_item("osid_max_rel_err_noisy", rep.comp_nsk_1d.osid_max_rel_err_noisy)?;
    cmp.set_item("strong_fd_max_rel_err_noisy", rep.comp_nsk_1d.strong_fd_max_rel_err_noisy)?;
    cmp.set_item("osid_noise_advantage", rep.comp_nsk_1d.osid_noise_advantage)?;
    cmp.set_item("osid_solve_ms", rep.comp_nsk_1d.osid_solve_ms)?;

    let v3d_list = PyList::empty(py);
    for row in &rep.vortex_3d_rows {
        let vd = PyDict::new(py);
        vd.set_item("grid_n", row.grid_n)?;
        vd.set_item("total_dof", row.total_dof)?;
        vd.set_item("rk4_stencil_evals", row.rk4_stencil_evals)?;
        vd.set_item("splat_galerkin_evals", row.splat_galerkin_evals)?;
        vd.set_item("rk4_ms", row.rk4_ms)?;
        vd.set_item("splat_analytic_ms", row.splat_analytic_ms)?;
        vd.set_item("splat_galerkin_ms", row.splat_galerkin_ms)?;
        vd.set_item("splat_snapshot_galerkin_ms", row.splat_snapshot_galerkin_ms)?;
        vd.set_item("analytic_speedup_vs_rk4", row.analytic_speedup_vs_rk4)?;
        vd.set_item("galerkin_speedup_vs_rk4", row.galerkin_speedup_vs_rk4)?;
        vd.set_item(
            "snapshot_galerkin_speedup_vs_rk4",
            row.snapshot_galerkin_speedup_vs_rk4,
        )?;
        vd.set_item("analytic_div_l2", row.analytic_div_l2)?;
        vd.set_item("analytic_pde_l2_err", row.analytic_pde_l2_err)?;
        vd.set_item("galerkin_rel_l2_err", row.galerkin_rel_l2_err)?;
        vd.set_item(
            "snapshot_galerkin_rel_l2_err",
            row.snapshot_galerkin_rel_l2_err,
        )?;
        v3d_list.append(vd)?;
    }

    let d = PyDict::new(py);
    d.set_item("sato_rows", sato_list)?;
    d.set_item("akns", ak)?;
    d.set_item("incomp_2d", inc)?;
    d.set_item("comp_nsk_1d", cmp)?;
    d.set_item("vortex_3d_rows", v3d_list)?;
    d.set_item("vortex_3d_osid_nu_err_noiseless", rep.vortex_3d_osid_nu_err_noiseless)?;
    d.set_item("vortex_3d_osid_nu_err_noisy", rep.vortex_3d_osid_nu_err_noisy)?;
    d.set_item("vortex_3d_strong_fd_nu_err_noisy", rep.vortex_3d_strong_fd_nu_err_noisy)?;
    d.set_item("vortex_3d_osid_noise_advantage", rep.vortex_3d_osid_noise_advantage)?;
    d.set_item("vortex_3d_pruning_ratio", rep.vortex_3d_pruning_ratio)?;
    d.set_item("vortex_3d_sweep_speedup_vs_25_rk4", rep.vortex_3d_sweep_speedup_vs_25_rk4)?;
    d.set_item("all_checks_passed", rep.all_checks_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_benchmark_dissipative_symplectic_systems<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let rep = dissipative_symplectic::benchmark_dissipative_symplectic_systems();

    let lin_list = PyList::empty(py);
    for row in &rep.linear_drag_rows {
        let rd = PyDict::new(py);
        rd.set_item("step_h", row.step_h)?;
        rd.set_item("sanders_m1_max_err", row.sanders_m1_max_err)?;
        rd.set_item("sanders_m2_max_err", row.sanders_m2_max_err)?;
        rd.set_item("implicit_euler_max_err", row.implicit_euler_max_err)?;
        rd.set_item("rk4_max_err", row.rk4_max_err)?;
        rd.set_item("rk4_blew_up", row.rk4_blew_up)?;
        rd.set_item("bateman_if_max_err", row.bateman_if_max_err)?;
        rd.set_item("sanders_m2_oscillated", row.sanders_m2_oscillated)?;
        lin_list.append(rd)?;
    }

    let quad_list = PyList::empty(py);
    for row in &rep.quadratic_drag_rows {
        let rd = PyDict::new(py);
        rd.set_item("step_h", row.step_h)?;
        rd.set_item("sanders_m1_max_err", row.sanders_m1_max_err)?;
        rd.set_item("sanders_m2_max_err", row.sanders_m2_max_err)?;
        rd.set_item("implicit_euler_max_err", row.implicit_euler_max_err)?;
        rd.set_item("rk4_max_err", row.rk4_max_err)?;
        rd.set_item("rk4_blew_up", row.rk4_blew_up)?;
        rd.set_item("osid_drag_coeff_err", row.osid_drag_coeff_err)?;
        quad_list.append(rd)?;
    }

    let pois_list = PyList::empty(py);
    for row in &rep.poiseuille_rows {
        let rd = PyDict::new(py);
        rd.set_item("step_h", row.step_h)?;
        rd.set_item("sanders_m1_max_err", row.sanders_m1_max_err)?;
        rd.set_item("sanders_m2_max_err", row.sanders_m2_max_err)?;
        rd.set_item("domain_ie_max_err", row.domain_ie_max_err)?;
        rd.set_item("domain_rk4_max_err", row.domain_rk4_max_err)?;
        rd.set_item("domain_rk4_blew_up", row.domain_rk4_blew_up)?;
        rd.set_item("multimode_bateman_max_err", row.multimode_bateman_max_err)?;
        rd.set_item(
            "bateman_vs_sanders_m1_gain",
            row.bateman_vs_sanders_m1_gain,
        )?;
        pois_list.append(rd)?;
    }

    let cy = PyDict::new(py);
    cy.set_item(
        "naive_yoshida4_diffusion_blew_up",
        rep.conformal_yoshida.naive_yoshida4_diffusion_blew_up,
    )?;
    cy.set_item(
        "naive_yoshida4_diffusion_max_abs",
        rep.conformal_yoshida.naive_yoshida4_diffusion_max_abs,
    )?;
    cy.set_item(
        "rk4_stiff_diffusion_blew_up",
        rep.conformal_yoshida.rk4_stiff_diffusion_blew_up,
    )?;
    cy.set_item(
        "bateman_stiff_diffusion_err",
        rep.conformal_yoshida.bateman_stiff_diffusion_err,
    )?;
    cy.set_item(
        "sanders_m1_stiff_diffusion_max_abs",
        rep.conformal_yoshida.sanders_m1_stiff_diffusion_max_abs,
    )?;
    cy.set_item("cs_yoshida4_evals", rep.conformal_yoshida.cs_yoshida4_evals)?;
    cy.set_item("rk4_evals", rep.conformal_yoshida.rk4_evals)?;
    cy.set_item(
        "cs_yoshida4_l2_err",
        rep.conformal_yoshida.cs_yoshida4_l2_err,
    )?;
    cy.set_item("cs_verlet_l2_err", rep.conformal_yoshida.cs_verlet_l2_err)?;
    cy.set_item(
        "sanders_m1_osc_l2_err",
        rep.conformal_yoshida.sanders_m1_osc_l2_err,
    )?;
    cy.set_item("rk4_osc_l2_err", rep.conformal_yoshida.rk4_osc_l2_err)?;
    cy.set_item("cs_yoshida4_ms", rep.conformal_yoshida.cs_yoshida4_ms)?;
    cy.set_item("rk4_osc_ms", rep.conformal_yoshida.rk4_osc_ms)?;
    cy.set_item(
        "osid_osc_omega2_err",
        rep.conformal_yoshida.osid_osc_omega2_err,
    )?;
    cy.set_item(
        "osid_osc_gamma_err",
        rep.conformal_yoshida.osid_osc_gamma_err,
    )?;
    cy.set_item(
        "osid_osc_lambda_err",
        rep.conformal_yoshida.osid_osc_lambda_err,
    )?;
    cy.set_item(
        "osid_osc_noisy_gain_vs_fd",
        rep.conformal_yoshida.osid_osc_noisy_gain_vs_fd,
    )?;

    let gt = PyDict::new(py);
    gt.set_item("c_th_ddf_over_c", rep.gddf_turner17.c_th_ddf_over_c)?;
    gt.set_item(
        "min_plucker_flux_product",
        rep.gddf_turner17.min_plucker_flux_product,
    )?;
    gt.set_item("max_abs_jq", rep.gddf_turner17.max_abs_jq)?;
    gt.set_item(
        "gddf_rel_me_speed_sq",
        rep.gddf_turner17.gddf_rel_me_speed_sq,
    )?;
    gt.set_item("nr_me_speed_sq", rep.gddf_turner17.nr_me_speed_sq)?;
    gt.set_item(
        "antenna_medium_interval",
        rep.gddf_turner17.antenna_medium_interval,
    )?;
    gt.set_item(
        "antenna_cherenkov_sin_sq",
        rep.gddf_turner17.antenna_cherenkov_sin_sq,
    )?;
    gt.set_item("tic_quench_margin", rep.gddf_turner17.tic_quench_margin)?;
    gt.set_item(
        "turner17_uv_transfer",
        rep.gddf_turner17.turner17_uv_transfer,
    )?;
    gt.set_item("bssn_exp_lapse_min", rep.gddf_turner17.bssn_exp_lapse_min)?;
    gt.set_item("model17b_eta_act", rep.gddf_turner17.model17b_eta_act)?;
    gt.set_item(
        "qfim_9ch_closure_residual",
        rep.gddf_turner17.qfim_9ch_closure_residual,
    )?;
    gt.set_item(
        "poiseuille_osid_nu_err_noiseless",
        rep.gddf_turner17.poiseuille_osid_nu_err_noiseless,
    )?;
    gt.set_item(
        "poiseuille_osid_nu_err_noisy",
        rep.gddf_turner17.poiseuille_osid_nu_err_noisy,
    )?;
    gt.set_item(
        "poiseuille_strong_fd_nu_err_noisy",
        rep.gddf_turner17.poiseuille_strong_fd_nu_err_noisy,
    )?;
    gt.set_item(
        "poiseuille_osid_noise_advantage",
        rep.gddf_turner17.poiseuille_osid_noise_advantage,
    )?;

    let mp = PyDict::new(py);
    mp.set_item(
        "gr12_slow_mode_overlap_after",
        rep.mpemba_dissipation.gr12_slow_mode_overlap_after,
    )?;
    mp.set_item(
        "strong_mpemba_t_cross",
        rep.mpemba_dissipation.strong_mpemba_t_cross,
    )?;
    mp.set_item(
        "bateman_d_hot_at_t15",
        rep.mpemba_dissipation.bateman_d_hot_at_t15,
    )?;
    mp.set_item(
        "bateman_d_cold_at_t15",
        rep.mpemba_dissipation.bateman_d_cold_at_t15,
    )?;
    mp.set_item(
        "sanders_m1_d_hot_at_t15",
        rep.mpemba_dissipation.sanders_m1_d_hot_at_t15,
    )?;
    mp.set_item(
        "sanders_m1_d_cold_at_t15",
        rep.mpemba_dissipation.sanders_m1_d_cold_at_t15,
    )?;
    mp.set_item(
        "sanders_m2_d_hot_at_t15",
        rep.mpemba_dissipation.sanders_m2_d_hot_at_t15,
    )?;
    mp.set_item(
        "sanders_m2_d_cold_at_t15",
        rep.mpemba_dissipation.sanders_m2_d_cold_at_t15,
    )?;
    mp.set_item(
        "sanders_m2_fast_factor",
        rep.mpemba_dissipation.sanders_m2_fast_factor,
    )?;
    mp.set_item(
        "sanders_m2_destroyed_crossing",
        rep.mpemba_dissipation.sanders_m2_destroyed_crossing,
    )?;
    mp.set_item(
        "gksl_hairpin_d_hot",
        rep.mpemba_dissipation.gksl_hairpin_d_hot,
    )?;
    mp.set_item(
        "gksl_hairpin_d_warm",
        rep.mpemba_dissipation.gksl_hairpin_d_warm,
    )?;
    mp.set_item(
        "gksl_hairpin_trap_before",
        rep.mpemba_dissipation.gksl_hairpin_trap_before,
    )?;
    mp.set_item(
        "gksl_hairpin_trap_after",
        rep.mpemba_dissipation.gksl_hairpin_trap_after,
    )?;
    mp.set_item(
        "gksl_hairpin_trace_err",
        rep.mpemba_dissipation.gksl_hairpin_trace_err,
    )?;
    mp.set_item(
        "gksl_mpemba_crossover",
        rep.mpemba_dissipation.gksl_mpemba_crossover,
    )?;
    mp.set_item(
        "closed_loop_q_over_kbtln2",
        rep.mpemba_dissipation.closed_loop_q_over_kbtln2,
    )?;

    let d = PyDict::new(py);
    d.set_item("linear_drag_rows", lin_list)?;
    d.set_item("quadratic_drag_rows", quad_list)?;
    d.set_item("poiseuille_rows", pois_list)?;
    d.set_item("conformal_yoshida", cy)?;
    d.set_item("gddf_turner17", gt)?;
    d.set_item("mpemba_dissipation", mp)?;
    d.set_item("all_checks_passed", rep.all_checks_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_multipartite_entanglement_and_entropy_siphoning<'py>(
    py: Python<'py>,
    temp_k: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = multipartite_entanglement::audit_multipartite_entanglement_and_entropy_siphoning(temp_k);
    let d = PyDict::new(py);
    d.set_item("ghz_three_tangle", r.ghz_three_tangle)?;
    d.set_item("w_three_tangle", r.w_three_tangle)?;
    d.set_item("blockade_3photon_phase_rad", r.blockade_3photon_phase_rad)?;
    d.set_item("pairwise_kerr_3photon_phase_rad", r.pairwise_kerr_3photon_phase_rad)?;
    d.set_item("ghz_over_w_wormhole_throat_ratio", r.ghz_over_w_wormhole_throat_ratio)?;
    d.set_item("readout_absorbed_energy_j", r.readout_absorbed_energy_j)?;
    d.set_item("werner_p_star", r.werner_p_star)?;
    d.set_item("werner_f_star", r.werner_f_star)?;
    d.set_item("local_erasure_heat_j_at_300k_f1", r.local_erasure_heat_j_at_300k_f1)?;
    d.set_item("closed_loop_heat_j_at_300k_f1", r.closed_loop_heat_j_at_300k_f1)?;
    d.set_item("local_cooling_power_uw_1thz_260q", r.local_cooling_power_uw_1thz_260q)?;
    d.set_item("gjw_unkeyed_m3_contrast", r.gjw_unkeyed_m3_contrast)?;
    d.set_item("gjw_m1_m3_contrast", r.gjw_m1_m3_contrast)?;
    d.set_item("gjw_m2_m3_contrast", r.gjw_m2_m3_contrast)?;
    d.set_item("gjw_m1_m2_m3_overdrive_contrast", r.gjw_m1_m2_m3_overdrive_contrast)?;
    d.set_item("gjw_throat_load_isolated", r.gjw_throat_load_isolated)?;
    d.set_item("mermin3_ghz_value", r.mermin3_ghz_value)?;
    d.set_item("svetlichny3_ghz_value", r.svetlichny3_ghz_value)?;
    d.set_item("landauer_300k_j", r.landauer_300k_j)?;
    d.set_item("parasitic_cooling_cutoff_j_at_f09", r.parasitic_cooling_cutoff_j_at_f09)?;
    d.set_item("all_ten_mpe_passed", r.all_ten_mpe_passed)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_compute_pz_design_q_factors<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyList>> {
    let rows = penrose_zeldovich_q::compute_pz_design_q_factors();
    let list = PyList::empty(py);
    for r in rows {
        let d = PyDict::new(py);
        d.set_item("design_id", r.design_id)?;
        d.set_item("design_name", r.design_name)?;
        d.set_item("q0_unloaded", r.q0_unloaded)?;
        d.set_item("rind_over_rloss", r.rind_over_rloss)?;
        d.set_item("r_load_matched_ohm", r.r_load_matched_ohm)?;
        d.set_item("eta_elec_matched", r.eta_elec_matched)?;
        d.set_item("q_eff_or_loaded", r.q_eff_or_loaded)?;
        d.set_item("superradiant_active", r.superradiant_active)?;
        d.set_item("q_plasma", r.q_plasma)?;
        d.set_item("eta_grid", r.eta_grid)?;
        d.set_item("q_engineering", r.q_engineering)?;
        list.append(d)?;
    }
    Ok(list)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_frc_kp2_soliton_fusion<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let rep = nuclear_fusion::audit_frc_kp2_soliton_fusion();
    let d = PyDict::new(py);
    d.set_item("gr24_collision_peak_u", rep.gr24_collision_peak_u)?;
    d.set_item("gr24_kp2_residual", rep.gr24_kp2_residual)?;
    d.set_item("gr24_klein_residual", rep.gr24_klein_residual)?;
    d.set_item("kdv3_train_u", rep.kdv3_train_u)?;
    d.set_item("kdv3_kp2_residual", rep.kdv3_kp2_residual)?;
    d.set_item("gr25_web_kp2_residual", rep.gr25_web_kp2_residual)?;
    d.set_item("akns_bright_nls_residual", rep.akns_bright_nls_residual)?;
    d.set_item("akns_dark_gpe_residual", rep.akns_dark_gpe_residual)?;
    d.set_item("qfim_total_six_channel", rep.qfim_total_six_channel)?;
    d.set_item("qfim_identity_residual", rep.qfim_identity_residual)?;
    d.set_item("qcrb_variance_floor_100shots", rep.qcrb_variance_floor_100shots)?;
    d.set_item(
        "pb11_nonthermal_brem_suppression",
        rep.pb11_nonthermal_brem_suppression,
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyclass(name = "AtscFecPipeline")]
pub struct PyAtscFecPipeline {
    inner: atsc::fec::AtscFecPipeline,
}

#[cfg(feature = "python")]
#[pymethods]
impl PyAtscFecPipeline {
    #[new]
    fn new() -> Self {
        Self {
            inner: atsc::fec::AtscFecPipeline::new(),
        }
    }

    fn on_field_sync(&mut self) {
        self.inner.on_field_sync();
    }

    fn process_segment(&mut self, wgsl_dibits: Vec<u32>) -> PyResult<(Vec<u8>, Option<usize>)> {
        let arr: [u32; 828] = wgsl_dibits
            .try_into()
            .map_err(|_| PyValueError::new_err("wgsl_dibits must have length 828"))?;
        let mut ts_out = Vec::with_capacity(188);
        let rs_res = self
            .inner
            .process_segment(&arr, &mut ts_out)
            .map_err(|e| PyValueError::new_err(e.to_string()))?;
        Ok((ts_out, rs_res.ok()))
    }
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n_syms=50000, alias_amp=0.35, noise_std=0.20))]
fn py_bench_atsc_gshp_vs_lms(
    n_syms: usize,
    alias_amp: f32,
    noise_std: f32,
) -> (f64, f64, f64, f64) {
    let (tx, rx) = atsc::bench::synth_atsc_channel(n_syms, alias_amp, noise_std);
    let (ser_lms, ms_lms) = atsc::bench::run_lms_dfe(&rx, &tx, 1e-4);
    let (ser_gshp, ms_gshp) = atsc::bench::run_gshp_osid_qci(&rx, &tx, 0.02);
    (ser_lms, ms_lms, ser_gshp, ms_gshp)
}

#[cfg(feature = "python")]
#[pyclass(name = "AtscTransmitterNode")]
#[derive(Clone)]
pub struct PyAtscTransmitterNode {
    #[pyo3(get, set)]
    pub pos_m: [f64; 3],
    #[pyo3(get, set)]
    pub carrier_hz: f64,
}

#[cfg(feature = "python")]
#[pymethods]
impl PyAtscTransmitterNode {
    #[new]
    fn new(pos_m: [f64; 3], carrier_hz: f64) -> Self {
        Self { pos_m, carrier_hz }
    }
}

#[cfg(feature = "python")]
#[pyclass(name = "AtscBistaticObservation")]
#[derive(Clone)]
pub struct PyAtscBistaticObservation {
    #[pyo3(get, set)]
    pub tx_idx: usize,
    #[pyo3(get, set)]
    pub tau_s: f64,
    #[pyo3(get, set)]
    pub nu_hz: f64,
    #[pyo3(get, set)]
    pub sigma_tau: f64,
    #[pyo3(get, set)]
    pub sigma_nu: f64,
    #[pyo3(get, set)]
    pub aoa_rad: Option<f64>,
}

#[cfg(feature = "python")]
#[pymethods]
impl PyAtscBistaticObservation {
    #[new]
    #[pyo3(signature = (tx_idx, tau_s, nu_hz, sigma_tau=5e-8, sigma_nu=0.5, aoa_rad=None))]
    fn new(
        tx_idx: usize,
        tau_s: f64,
        nu_hz: f64,
        sigma_tau: f64,
        sigma_nu: f64,
        aoa_rad: Option<f64>,
    ) -> Self {
        Self {
            tx_idx,
            tau_s,
            nu_hz,
            sigma_tau,
            sigma_nu,
            aoa_rad,
        }
    }
}

#[cfg(feature = "python")]
#[pyclass(name = "AtscOcclusionState")]
pub struct PyAtscOcclusionState {
    #[pyo3(get)]
    pub pos_m: [f64; 3],
    #[pyo3(get)]
    pub vel_mps: [f64; 3],
    #[pyo3(get)]
    pub residual_norm: f64,
    #[pyo3(get)]
    pub iterations: usize,
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (rx_pos_m, transmitters, obs, init_pos_m=[0.0, 0.0, 100.0], init_vel_mps=[0.0, 0.0, 0.0], max_iters=25))]
fn py_solve_atsc_occlusion_3d(
    py: Python<'_>,
    rx_pos_m: [f64; 3],
    transmitters: Vec<Py<PyAtscTransmitterNode>>,
    obs: Vec<Py<PyAtscBistaticObservation>>,
    init_pos_m: [f64; 3],
    init_vel_mps: [f64; 3],
    max_iters: usize,
) -> PyResult<Option<PyAtscOcclusionState>> {
    let txs: Vec<atsc::occlusion_solver::TransmitterNode> = transmitters
        .into_iter()
        .map(|t| {
            let t = t.borrow(py);
            atsc::occlusion_solver::TransmitterNode {
                pos_m: t.pos_m,
                carrier_hz: t.carrier_hz,
            }
        })
        .collect();
    let observations: Vec<atsc::occlusion_solver::BistaticObservation> = obs
        .into_iter()
        .map(|o| {
            let o = o.borrow(py);
            atsc::occlusion_solver::BistaticObservation {
                tx_idx: o.tx_idx,
                tau_s: o.tau_s,
                nu_hz: o.nu_hz,
                sigma_tau: o.sigma_tau,
                sigma_nu: o.sigma_nu,
                aoa_rad: o.aoa_rad,
            }
        })
        .collect();
    Ok(atsc::occlusion_solver::solve_occlusion_3d(
        rx_pos_m,
        &txs,
        &observations,
        init_pos_m,
        init_vel_mps,
        max_iters,
    )
    .map(|s| PyAtscOcclusionState {
        pos_m: s.pos_m,
        vel_mps: s.vel_mps,
        residual_norm: s.residual_norm,
        iterations: s.iterations,
    }))
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_atsc_project_q4(coords: [[f64; 2]; 6]) -> ([[f64; 2]; 6], f64, f64) {
    let p = atsc::bench::Plucker6 {
        p12: coords[0],
        p13: coords[1],
        p14: coords[2],
        p23: coords[3],
        p24: coords[4],
        p34: coords[5],
    };
    let rb = atsc::bench::klein_quadric_residual(p);
    let r_before = (rb[0] * rb[0] + rb[1] * rb[1]).sqrt();
    let q = atsc::bench::project_q4(p);
    let ra = atsc::bench::klein_quadric_residual(q);
    let r_after = (ra[0] * ra[0] + ra[1] * ra[1]).sqrt();
    (
        [q.p12, q.p13, q.p14, q.p23, q.p24, q.p34],
        r_before,
        r_after,
    )
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_atsc_qci_causal_asymmetry(
    z_plus: Vec<[f64; 2]>,
    z_minus: Vec<[f64; 2]>,
    lag: usize,
) -> f64 {
    atsc::bench::qci_causal_asymmetry(&z_plus, &z_minus, lag)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_atsc_alias_fold_2x(spectrum: Vec<[f32; 2]>) -> Vec<[f32; 2]> {
    atsc::single_stick::alias_fold_2x(&spectrum)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_atsc_single_stick_decode_cu8(raw_cu8: Vec<u8>) -> (Vec<u8>, f64, f64, f64, usize) {
    let iq = atsc::single_stick::decode_cu8_iq(&raw_cu8);
    let mut dec = atsc::single_stick::SingleStickAliasedDecoder::default();
    dec.on_field_sync();
    let mut ts_out = Vec::with_capacity(188);
    let res = dec.decode_segment(&iq, &mut ts_out);
    (
        ts_out,
        res.q4_residual_before,
        res.q4_residual_after,
        res.qci_asymmetry,
        res.erasures_flagged,
    )
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_lhat_v3_v4_v5_critique_metrics<'py>(
    py: Python<'py>,
    m_depth: f64,
    m_0: f64,
    g_opa: f64,
    g_eod: f64,
    c_usable: f64,
    b_bf16: f64,
    b_trit: f64,
    b_meta: f64,
    s_sparse: f64,
    n_oam_arch: usize,
    n_bragg: usize,
    n_pol_lambda: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let d = PyDict::new(py);
    d.set_item(
        "compensated_readout_gain",
        lhat::lhat_compensated_readout_gain(m_depth, m_0, g_opa, g_eod),
    )?;
    d.set_item(
        "bitmap_effective_bf16_tb",
        lhat::lhat_bitmap_ternary_effective_capacity_tb(
            c_usable, b_bf16, b_trit, b_meta, s_sparse,
        ),
    )?;
    d.set_item(
        "archival_mux",
        lhat::lhat_archival_mux(n_oam_arch, n_bragg, n_pol_lambda),
    )?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_mna_solve_divider_dc(v_in: f64, r1: f64, r2: f64) -> PyResult<f64> {
    use grassmannian_circuit_sim::{MnaElement, mna_solve_dc};
    let sol = mna_solve_dc(
        2,
        &[
            MnaElement::VoltageSource {
                n_pos: 1,
                n_neg: 0,
                v_volt: v_in,
            },
            MnaElement::Resistor {
                n1: 1,
                n2: 2,
                r_ohm: r1,
            },
            MnaElement::Resistor {
                n1: 2,
                n2: 0,
                r_ohm: r2,
            },
        ],
    )
    .map_err(pyo3::exceptions::PyValueError::new_err)?;
    Ok(sol[1])
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_mna_rc_transient_be(
    v_in: f64,
    r_ohm: f64,
    c_farad: f64,
    dt_s: f64,
    steps: usize,
    v0: f64,
) -> PyResult<(Vec<f64>, Vec<f64>)> {
    grassmannian_circuit_sim::mna_rc_transient_be(v_in, r_ohm, c_farad, dt_s, steps, v0)
        .map_err(pyo3::exceptions::PyValueError::new_err)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_grassmannian_circuit_sim_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let r = grassmannian_circuit_sim::run_grassmannian_circuit_sim_audit()
        .map_err(pyo3::exceptions::PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("mna_divider_vout_v", r.mna_divider_vout_v)?;
    d.set_item("mna_rc_final_v", r.mna_rc_final_v)?;
    d.set_item("lhat_v5_readout_gain_balanced", r.lhat_v5_readout_gain_balanced)?;
    d.set_item("lhat_v5_bitmap_capacity_tb", r.lhat_v5_bitmap_capacity_tb)?;
    d.set_item("sa_bleach_delta", r.sa_bleach_delta)?;
    d.set_item("rtd_ndr_conductance_s", r.rtd_ndr_conductance_s)?;
    d.set_item("pcm_contrast", r.pcm_contrast)?;
    d.set_item("dicke_peak_ratio", r.dicke_peak_ratio)?;
    d.set_item("fredkin_involution_ok", r.fredkin_involution_ok)?;
    d.set_item("adder_all8_ok", r.adder_all8_ok)?;
    d.set_item("all_optical_lif_spiked", r.all_optical_lif_spiked)?;
    d.set_item("qci_gxc_spin_pol_dim", r.qci_gxc_spin_pol_dim)?;
    d.set_item("qci_gxc_ks_energy_ha", r.qci_gxc_ks_energy_ha)?;
    d.set_item("cayley_norm_sq", r.cayley_norm_sq)?;
    d.set_item("mcweeny_mid", r.mcweeny_mid)?;
    d.set_item("corr_entropy_half", r.corr_entropy_half)?;
    d.set_item("qfim_3m_closure_err", r.qfim_3m_closure_err)?;
    d.set_item("qfim_step_ratio", r.qfim_step_ratio)?;
    d.set_item("semi_dirac_klein_ratio", r.semi_dirac_klein_ratio)?;
    d.set_item("semi_dirac_canal_tan_sq", r.semi_dirac_canal_tan_sq)?;
    d.set_item("semi_dirac_thz_contrast", r.semi_dirac_thz_contrast)?;
    d.set_item("semi_dirac_zt_aniso_gain", r.semi_dirac_zt_aniso_gain)?;
    d.set_item("semi_dirac_dit_coherence_gain", r.semi_dirac_dit_coherence_gain)?;
    d.set_item("spp_step_1550_nm", r.spp_step_1550_nm)?;
    d.set_item("cp_compression_ratio", r.cp_compression_ratio)?;
    d.set_item("qudit_dim_hierarchy_ok", r.qudit_dim_hierarchy_ok)?;
    d.set_item("qudit_10x100_gt_2p66", r.qudit_10x100_gt_2p66)?;
    d.set_item("ckw_ghz_tangle", r.ckw_ghz_tangle)?;
    d.set_item("ckw_w_tangle", r.ckw_w_tangle)?;
    d.set_item("werner_p_star", r.werner_p_star)?;
    d.set_item("werner_f_star", r.werner_f_star)?;
    d.set_item("werner_s_half", r.werner_s_half)?;
    d.set_item("dispersive_absorbed_j", r.dispersive_absorbed_j)?;
    d.set_item("tequila_gr26_plucker_dim", r.tequila_gr26_plucker_dim)?;
    d.set_item("tequila_gr36_plucker_dim", r.tequila_gr36_plucker_dim)?;
    d.set_item(
        "tequila_gr26_compression_ratio",
        r.tequila_gr26_compression_ratio,
    )?;
    d.set_item("tequila_bell_plucker_res", r.tequila_bell_plucker_res)?;
    d.set_item("tequila_bell_vrc_res", r.tequila_bell_vrc_res)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_optical_amplification_devices_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = grassmannian_circuit_sim::run_optical_amplification_devices_audit()
        .map_err(pyo3::exceptions::PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("rgo_polycbd_f_enz", a.rgo_polycbd_f_enz)?;
    d.set_item("rgo_polycbd_blue_shift_ratio", a.rgo_polycbd_blue_shift_ratio)?;
    d.set_item("rgo_acnt_reset_ns", a.rgo_acnt_reset_ns)?;
    d.set_item("lcs_sted_linewidth_nm", a.lcs_sted_linewidth_nm)?;
    d.set_item("rtg_bandwidth_mev", a.rtg_bandwidth_mev)?;
    d.set_item("rpg_bandwidth_mev", a.rpg_bandwidth_mev)?;
    d.set_item("vortex_via_oam_out", a.vortex_via_oam_out)?;
    d.set_item("vortex_via_arc_factor_sq", a.vortex_via_arc_factor_sq)?;
    d.set_item("aqm_kelvin_v_sq", a.aqm_kelvin_v_sq)?;
    d.set_item("aqm_cbf_safe_power", a.aqm_cbf_safe_power)?;
    d.set_item("shg_opa_amp_gain", a.shg_opa_amp_gain)?;
    d.set_item("shg_opa_sq_gain", a.shg_opa_sq_gain)?;
    d.set_item("shg_opa_gate_net_sq", a.shg_opa_gate_net_sq)?;
    d.set_item("rgo_nyquist_pitch_nm", a.rgo_nyquist_pitch_nm)?;
    d.set_item("rgo_pauli_blocked_alpha", a.rgo_pauli_blocked_alpha)?;
    d.set_item("gte_phase_boost", a.gte_phase_boost)?;
    d.set_item("gte_reflectance_sq", a.gte_reflectance_sq)?;
    d.set_item("rgo_speckle_c2", a.rgo_speckle_c2)?;
    d.set_item("rgo_disp_reset_ns", a.rgo_disp_reset_ns)?;
    d.set_item("epaper_switch_ms", a.epaper_switch_ms)?;
    d.set_item("bio_tpu_clear_t", a.bio_tpu_clear_t)?;
    d.set_item("bio_tpu_blackout_t", a.bio_tpu_blackout_t)?;
    d.set_item("cnc_bragg_green_nm", a.cnc_bragg_green_nm)?;
    d.set_item("nd_shg_amber_nm", a.nd_shg_amber_nm)?;
    d.set_item("nv_odmr_mhz", a.nv_odmr_mhz)?;
    d.set_item("cnc_net_link_gain_db", a.cnc_net_link_gain_db)?;
    d.set_item("cbas_fresnel_reflectance", a.cbas_fresnel_reflectance)?;
    d.set_item("scarf_taper_loss", a.scarf_taper_loss)?;
    d.set_item("nv_purcell_factor", a.nv_purcell_factor)?;
    d.set_item("penrose_max_eff", a.penrose_max_eff)?;
    d.set_item("zeldovich_r2", a.zeldovich_r2)?;
    d.set_item("yang_eod_ratio", a.yang_eod_ratio)?;
    d.set_item("gsa_half_bleach_alpha", a.gsa_half_bleach_alpha)?;
    d.set_item("lhat_v2_raw_tb", a.lhat_v2_raw_tb)?;
    d.set_item("lhat_v2_usable_tb", a.lhat_v2_usable_tb)?;
    d.set_item("lhat_v2_recovery_ratio", a.lhat_v2_recovery_ratio)?;
    d.set_item("iodine_shelved_retention", a.iodine_shelved_retention)?;
    d.set_item("anti_stokes_cop_n20", a.anti_stokes_cop_n20)?;
    d.set_item("super_hpbh_practical_cop", a.super_hpbh_practical_cop)?;
    d.set_item("super_hpbh_carnot_cop", a.super_hpbh_carnot_cop)?;
    d.set_item("lhat_v1_mux", a.lhat_v1_mux)?;
    d.set_item("lhat_v1_raw_tb", a.lhat_v1_raw_tb)?;
    d.set_item("vacnt_quench_ps", a.vacnt_quench_ps)?;
    d.set_item("qft_rk_delta_t_c", a.qft_rk_delta_t_c)?;
    d.set_item("polariton_rabi_gap", a.polariton_rabi_gap)?;
    d.set_item("polariton_reconstructed_g2", a.polariton_reconstructed_g2)?;
    d.set_item("spp_n_eff_sq", a.spp_n_eff_sq)?;
    d.set_item("spp_skin_depth_ratio", a.spp_skin_depth_ratio)?;
    d.set_item("spp_reconstructed_ratio", a.spp_reconstructed_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_plan_cnc_repeaters_and_bands<'py>(
    py: Python<'py>,
    total_len_m: f64,
    alpha_db_per_m: f64,
    gain_per_station_db: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let p = grassmannian_circuit_sim::plan_cnc_periodic_repeaters(
        total_len_m,
        alpha_db_per_m,
        gain_per_station_db,
    )
    .map_err(pyo3::exceptions::PyValueError::new_err)?;
    let bands: Vec<(f64, f64, &str, &str)> = grassmannian_circuit_sim::standard_optical_bands()
        .into_iter()
        .map(|b| (b.wavelength_nm, b.photon_energy_ev, b.domain, b.standard))
        .collect();
    let d = PyDict::new(py);
    d.set_item("max_spacing_m", p.max_spacing_m)?;
    d.set_item("station_count_ceil", p.station_count_ceil)?;
    d.set_item("actual_spacing_m", p.actual_spacing_m)?;
    d.set_item("per_station_required_db", p.per_station_required_db)?;
    d.set_item("net_link_gain_db", p.net_link_gain_db)?;
    d.set_item("planck_suppression_sq_1550nm", p.planck_suppression_sq_1550nm)?;
    d.set_item("bands", bands)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_stratton_chu_extensions_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = stratton_chu_fdtd::run_stratton_chu_extensions_audit();
    let d = PyDict::new(py);
    d.set_item("kottler_vs_franz_rel_err", a.kottler_vs_franz_rel_err)?;
    d.set_item("sc_no_rim_vs_franz_rel_err", a.sc_no_rim_vs_franz_rel_err)?;
    d.set_item("franz_h_vs_kottler_rel_err", a.franz_h_vs_kottler_rel_err)?;
    d.set_item("self_term_unit_square", a.self_term_unit_square)?;
    d.set_item("self_term_vs_eq_area_disk_ratio", a.self_term_vs_eq_area_disk_ratio)?;
    d.set_item("smooth_rem_limit_err", a.smooth_rem_limit_err)?;
    d.set_item("drude_enz_omega", a.drude_enz_omega)?;
    d.set_item("drude_enz_real_part", a.drude_enz_real_part)?;
    d.set_item("drude_enz_imag_part", a.drude_enz_imag_part)?;
    d.set_item("drude_yee_initial_energy", a.drude_yee_initial_energy)?;
    d.set_item("drude_yee_final_energy", a.drude_yee_final_energy)?;
    d.set_item("drude_yee_passive", a.drude_yee_passive)?;
    d.set_item("chiral_plus_fminus_residual", a.chiral_plus_fminus_residual)?;
    d.set_item("chiral_plus_plane_wave_err", a.chiral_plus_plane_wave_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_e_rel_zero_ladder<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let l = stratton_chu_fdtd::run_e_rel_zero_ladder();
    let d = PyDict::new(py);
    d.set_item("exact_ratio", l.exact_ratio)?;
    d.set_item("approx_2_over_kr", l.approx_2_over_kr)?;
    d.set_item("approx_2_over_kr_rel_err", l.approx_2_over_kr_rel_err)?;
    d.set_item("yee_24_ratio", l.yee_24_ratio)?;
    d.set_item("yee_24_rel_err", l.yee_24_rel_err)?;
    d.set_item("yee_30_mur_kyee_ratio", l.yee_30_mur_kyee_ratio)?;
    d.set_item("yee_30_mur_kyee_rel_err", l.yee_30_mur_kyee_rel_err)?;
    d.set_item("rs_mid_n8_rel_err", l.rs_mid_n8_rel_err)?;
    d.set_item("rs_mid_n16_rel_err", l.rs_mid_n16_rel_err)?;
    d.set_item("rs_richardson_n8_n16_ratio", l.rs_richardson_n8_n16_ratio)?;
    d.set_item("rs_richardson_n8_n16_rel_err", l.rs_richardson_n8_n16_rel_err)?;
    d.set_item("rs_gl8_sub1_rel_err", l.rs_gl8_sub1_rel_err)?;
    d.set_item("rs_gl8_sub2_ratio", l.rs_gl8_sub2_ratio)?;
    d.set_item("rs_gl8_sub2_rel_err", l.rs_gl8_sub2_rel_err)?;
    d.set_item("rs_gl8_sub2_field_err", l.rs_gl8_sub2_field_err)?;
    d.set_item("qci_gxc_zero_residual_rel_err", l.qci_gxc_zero_residual_rel_err)?;
    d.set_item("qci_gxc_perturbed_residual_err", l.qci_gxc_perturbed_residual_err)?;
    d.set_item("cayley_duality_norm_err", l.cayley_duality_norm_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_soliton_telemetry_diagnostics() -> String {
    soliton_bus_arch::run_all_soliton_telemetry_diagnostics_json()
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_nash_division_free_2x2<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
) -> PyResult<Bound<'py, PyDict>> {
    if a.len() != 4 || b.len() != 4 {
        return Err(PyValueError::new_err("a and b must each have length 4"));
    }
    let ev = grassmannian_nash::division_free_2x2_eval(
        [a[0], a[1], a[2], a[3]],
        [b[0], b[1], b[2], b[3]],
    );
    let d = PyDict::new(py);
    d.set_item("pure_mask", ev.pure_mask)?;
    d.set_item("wy", ev.wy.to_vec())?;
    d.set_item("wx", ev.wx.to_vec())?;
    d.set_item("u_num", ev.u_num)?;
    d.set_item("v_num", ev.v_num)?;
    d.set_item("has_mixed", ev.has_mixed)?;
    d.set_item("segre_residual", ev.segre_residual)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (grid=128, lo=-2.0, hi=4.0))]
fn py_nash_sweep_2x2_phase_diagram<'py>(
    py: Python<'py>,
    grid: usize,
    lo: f64,
    hi: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if grid == 0 || !lo.is_finite() || !hi.is_finite() {
        return Err(PyValueError::new_err("grid must be >= 1 and lo/hi must be finite"));
    }
    let rep = grassmannian_nash::sweep_2x2_phase_diagram(grid, lo, hi);
    let d = PyDict::new(py);
    d.set_item("grid", rep.grid)?;
    d.set_item("total_games", rep.total_games)?;
    d.set_item("max_segre_residual", rep.max_segre_residual)?;
    d.set_item("regimes", rep.regimes)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (grid=1024, lo=-2.0, hi=4.0))]
fn py_nash_sweep_1024_dpp_audit<'py>(
    py: Python<'py>,
    grid: usize,
    lo: f64,
    hi: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if grid == 0 || !lo.is_finite() || !hi.is_finite() {
        return Err(PyValueError::new_err("grid must be >= 1 and lo/hi must be finite"));
    }
    let rep = grassmannian_nash::sweep_2x2_phase_diagram_with_dpp(grid, lo, hi);
    let d = PyDict::new(py);
    d.set_item("grid", rep.grid)?;
    d.set_item("total_games", rep.total_games)?;
    d.set_item("sweep_ms", rep.sweep_ms)?;
    d.set_item("max_segre_residual", rep.max_segre_residual)?;
    d.set_item("regimes", rep.regimes)?;
    d.set_item("q1_dpp_equilibria", rep.q1_dpp_equilibria)?;
    d.set_item("q2_dpp_equilibria", rep.q2_dpp_equilibria)?;
    d.set_item("q3_dpp_equilibria", rep.q3_dpp_equilibria)?;
    d.set_item("q4_dpp_equilibria", rep.q4_dpp_equilibria)?;
    d.set_item("q1_dpp_logdet", rep.q1_dpp_logdet)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, tol=1e-9))]
fn py_nash_degenerate_continua_2x2<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    tol: f64,
) -> PyResult<Bound<'py, PyList>> {
    if a.len() != 4 || b.len() != 4 {
        return Err(PyValueError::new_err("a and b must have 4 elements"));
    }
    let comps = grassmannian_nash::enumerate_2x2_nash_components(
        [a[0], a[1], a[2], a[3]],
        [b[0], b[1], b[2], b[3]],
        tol,
    );
    let out = PyList::empty(py);
    for c in comps {
        let d = PyDict::new(py);
        d.set_item("x0_lo", c.x0_lo)?;
        d.set_item("x0_hi", c.x0_hi)?;
        d.set_item("y0_lo", c.y0_lo)?;
        d.set_item("y0_hi", c.y0_hi)?;
        d.set_item("is_continuum", c.is_continuum)?;
        out.append(d)?;
    }
    Ok(out)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, m, n, tol=1e-9))]
fn py_nash_degenerate_continua_mxn<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    m: usize,
    n: usize,
    tol: f64,
) -> PyResult<Bound<'py, PyList>> {
    if a.len() != m * n || b.len() != m * n {
        return Err(PyValueError::new_err("a and b must have length m * n"));
    }
    let comps = grassmannian_nash::enumerate_mxn_nash_components(&a, &b, m, n, tol);
    let out = PyList::empty(py);
    for c in comps {
        let d = PyDict::new(py);
        d.set_item("x_vertices", c.x_vertices)?;
        d.set_item("y_vertices", c.y_vertices)?;
        d.set_item("is_continuum", c.is_continuum)?;
        out.append(d)?;
    }
    Ok(out)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n, shift=2.0, steps=200, lr=0.08, beta=0.15, tol=1e-9))]
fn py_nash_generalized_rps_warm_start<'py>(
    py: Python<'py>,
    n: usize,
    shift: f64,
    steps: usize,
    lr: f64,
    beta: f64,
    tol: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if n < 3 || n % 2 == 0 {
        return Err(PyValueError::new_err("n must be an odd integer >= 3"));
    }
    let (a, b) = grassmannian_nash::generalized_rps_matrices(n, shift);
    let ws = grassmannian_nash::qfim_mpemba_warm_start(&a, &b, n, n, steps, lr, beta, tol)
        .ok_or_else(|| PyValueError::new_err("warm start did not certify equilibrium"))?;
    let d = PyDict::new(py);
    d.set_item("x", ws.x)?;
    d.set_item("y", ws.y)?;
    d.set_item("nodes_checked", ws.nodes_checked)?;
    d.set_item("s1", ws.s1)?;
    d.set_item("s2", ws.s2)?;
    d.set_item("u", ws.u)?;
    d.set_item("v", ws.v)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, m, n, k_ens=6, steps=350, lr=0.12, dpp_weight=0.06, eps_reg=1e-3, tol=1e-8))]
#[allow(clippy::too_many_arguments)]
fn py_nash_gebr_dpp_multi<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    m: usize,
    n: usize,
    k_ens: usize,
    steps: usize,
    lr: f64,
    dpp_weight: f64,
    eps_reg: f64,
    tol: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if m == 0 || n == 0 || k_ens == 0 || a.len() != m * n || b.len() != m * n {
        return Err(PyValueError::new_err("m, n, k_ens must be >= 1 and a/b must have length m * n"));
    }
    let res = grassmannian_nash::gebr_dpp_multi_nash(&a, &b, m, n, k_ens, steps, lr, dpp_weight, eps_reg, tol);
    let list = PyList::empty(py);
    for eq in res.equilibria {
        let ed = PyDict::new(py);
        ed.set_item("s1", eq.s1)?;
        ed.set_item("s2", eq.s2)?;
        ed.set_item("x", eq.x)?;
        ed.set_item("y", eq.y)?;
        ed.set_item("u", eq.u)?;
        ed.set_item("v", eq.v)?;
        ed.set_item("orientation_sign", eq.orientation_sign)?;
        ed.set_item("max_dev_regret", eq.max_dev_regret)?;
        ed.set_item("active_prob_margin", eq.active_prob_margin)?;
        ed.set_item("inactive_br_slack", eq.inactive_br_slack)?;
        list.append(ed)?;
    }
    let d = PyDict::new(py);
    d.set_item("equilibria", list)?;
    d.set_item("iters_run", res.iters_run)?;
    d.set_item("final_logdet_g", res.final_logdet_g)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_nash_ihara_bass_and_cocycles<'py>(
    py: Python<'py>,
    num_vertices: usize,
    edges: Vec<(usize, usize)>,
    u: f64,
    cycle_signs: Vec<i8>,
) -> PyResult<Bound<'py, PyDict>> {
    if num_vertices == 0 || !u.is_finite() {
        return Err(PyValueError::new_err("num_vertices must be >= 1 and u must be finite"));
    }
    if edges.iter().any(|&(a, b)| a >= num_vertices || b >= num_vertices) {
        return Err(PyValueError::new_err("edge vertex index out of bounds"));
    }
    if cycle_signs.iter().any(|&s| s != 1 && s != -1) {
        return Err(PyValueError::new_err("cycle_signs entries must be +1 or -1"));
    }
    if edges.len() < num_vertices && (u.abs() - 1.0).abs() < 1e-15 {
        return Err(PyValueError::new_err("u = +-1 is singular when |E| < |V|"));
    }
    let r = grassmannian_nash::ihara_bass_and_cocycles(num_vertices, &edges, u, &cycle_signs);
    let d = PyDict::new(py);
    d.set_item("bass_lhs", r.bass_lhs)?;
    d.set_item("bass_rhs", r.bass_rhs)?;
    d.set_item("bass_abs_diff", r.bass_abs_diff)?;
    d.set_item("spectral_radius_b", r.spectral_radius_b)?;
    d.set_item("holonomy_1_cocycle", r.holonomy_1_cocycle)?;
    d.set_item("product_2_cocycle", r.product_2_cocycle)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a0, b0, a1, b1, m, n, init_s1, init_s2, steps=400, margin_tol=1e-3, tol=1e-8))]
#[allow(clippy::too_many_arguments)]
fn py_nash_gxc_homotopy_track<'py>(
    py: Python<'py>,
    a0: Vec<f64>,
    b0: Vec<f64>,
    a1: Vec<f64>,
    b1: Vec<f64>,
    m: usize,
    n: usize,
    init_s1: Vec<usize>,
    init_s2: Vec<usize>,
    steps: usize,
    margin_tol: f64,
    tol: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if steps == 0
        || m == 0
        || n == 0
        || a0.len() != m * n
        || b0.len() != m * n
        || a1.len() != m * n
        || b1.len() != m * n
    {
        return Err(PyValueError::new_err(
            "invalid dimensions or steps=0 for homotopy tracker",
        ));
    }
    if init_s1.iter().any(|&i| i >= m) || init_s2.iter().any(|&j| j >= n) {
        return Err(PyValueError::new_err("initial support index out of bounds"));
    }
    let r = grassmannian_nash::gxc_homotopy_track(
        &a0, &b0, &a1, &b1, m, n, &init_s1, &init_s2, steps, margin_tol, tol,
    )
    .ok_or_else(|| PyValueError::new_err("homotopy tracker failed to certify path"))?;
    let d = PyDict::new(py);
    d.set_item("gxc_steps", r.gxc_steps)?;
    d.set_item("full_solves", r.full_solves)?;
    d.set_item("pivots", r.pivots)?;
    d.set_item("end_s1", r.end_s1)?;
    d.set_item("end_s2", r.end_s2)?;
    d.set_item("end_x", r.end_x)?;
    d.set_item("end_y", r.end_y)?;
    d.set_item("end_u", r.end_u)?;
    d.set_item("end_v", r.end_v)?;
    d.set_item("drift_vs_cold", r.drift_vs_cold)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a_sub, k, eps=1e-6))]
fn py_nash_plabic_vrc_probe<'py>(
    py: Python<'py>,
    a_sub: Vec<f64>,
    k: usize,
    eps: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if k == 0 || a_sub.len() != k * k || !eps.is_finite() || eps <= 0.0 {
        return Err(PyValueError::new_err("k must be >= 1, a_sub length k*k, and eps > 0"));
    }
    let r = grassmannian_nash::plabic_vrc_regularized_probe(&a_sub, k, eps);
    let d = PyDict::new(py);
    d.set_item("real_shadow", r.real_shadow)?;
    d.set_item("max_imag_leakage", r.max_imag_leakage)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_nash_zampetakis_n_sources<'py>(py: Python<'py>, n: i128) -> PyResult<Bound<'py, PyDict>> {
    if n.abs() > 1_000_000 {
        return Err(PyValueError::new_err("|n| must be <= 1_000_000 to avoid i128 overflow"));
    }
    let r = grassmannian_nash::zampetakis_n_sources_check(n);
    let d = PyDict::new(py);
    d.set_item("n", r.n)?;
    d.set_item("l_count", r.l_count)?;
    d.set_item("h_count", r.h_count)?;
    d.set_item("doubled_signed_excess", r.doubled_signed_excess)?;
    d.set_item("matches_2n", r.matches_2n)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_nash_grover_qubit_estimate<'py>(
    py: Python<'py>,
    m: usize,
    n: usize,
    max_abs_entry: u64,
) -> PyResult<Bound<'py, PyDict>> {
    if m == 0 || n == 0 {
        return Err(PyValueError::new_err("m and n must be >= 1"));
    }
    let r = grassmannian_nash::grover_oracle_qubit_estimate(m, n, max_abs_entry);
    let d = PyDict::new(py);
    d.set_item("support_qubits", r.support_qubits)?;
    d.set_item("bit_width_b", r.bit_width_b)?;
    d.set_item("minor_ancillas", r.minor_ancillas)?;
    d.set_item("flag_qubits", r.flag_qubits)?;
    d.set_item("scratch_qubits", r.scratch_qubits)?;
    d.set_item("total_qubits", r.total_qubits)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_audit_nash_equilibrium<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let r = grassmannian_nash::audit_nash_equilibrium_check_figures();
    let d = PyDict::new(py);
    d.set_item("bos_mixed_u", r.bos_mixed_u)?;
    d.set_item("bos_mixed_v", r.bos_mixed_v)?;
    d.set_item("bos_max_dev_regret", r.bos_max_dev_regret)?;
    d.set_item("rps_max_err", r.rps_max_err)?;
    d.set_item("gen_rps_15_err", r.gen_rps_15_err)?;
    d.set_item("gen_rps_25_err", r.gen_rps_25_err)?;
    d.set_item("phase_max_segre_residual", r.phase_max_segre_residual)?;
    d.set_item("ihara_bass_abs_diff", r.ihara_bass_abs_diff)?;
    d.set_item("ihara_holonomy_1", r.ihara_holonomy_1)?;
    d.set_item("ihara_product_2", r.ihara_product_2)?;
    d.set_item("homotopy_pivots", r.homotopy_pivots)?;
    d.set_item("homotopy_drift", r.homotopy_drift)?;
    d.set_item("vrc_max_imag_leakage", r.vrc_max_imag_leakage)?;
    d.set_item("zampetakis_15_matches", r.zampetakis_15_matches)?;
    d.set_item("bos_grover_total_qubits", r.bos_grover_total_qubits)?;
    d.set_item("rps_grover_total_qubits", r.rps_grover_total_qubits)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_option_plucker_2x2<'py>(py: Python<'py>, a: Vec<f64>) -> PyResult<Bound<'py, PyDict>> {
    if a.len() != 4 {
        return Err(PyValueError::new_err("a must have 4 elements"));
    }
    let r = option_pricing_game::option_plucker_zero_sum_2x2([a[0], a[1], a[2], a[3]]);
    let d = PyDict::new(py);
    d.set_item("is_interior", r.is_interior)?;
    d.set_item("p", r.p.to_vec())?;
    d.set_item("q", r.q.to_vec())?;
    d.set_item("value", r.value)?;
    d.set_item("upper_val", r.upper_val)?;
    d.set_item("lower_val", r.lower_val)?;
    d.set_item("p_minors", r.p_minors.to_vec())?;
    d.set_item("q_minors", r.q_minors.to_vec())?;
    d.set_item("det", r.det)?;
    d.set_item("denom", r.denom)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (tau_q=0.05, d=0.04, t_horizon=0.25, nx=201, l_half=2.0, wing_cutoff=0.45))]
fn py_option_lord_shulman_bs<'py>(
    py: Python<'py>,
    tau_q: f64,
    d: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
    wing_cutoff: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if nx < 3 {
        return Err(PyValueError::new_err("nx must be >= 3"));
    }
    let r = option_pricing_game::solve_lord_shulman_bs(tau_q, d, t_horizon, nx, l_half, wing_cutoff);
    let dict = PyDict::new(py);
    dict.set_item("x", r.x)?;
    dict.set_item("u", r.u)?;
    dict.set_item("wing_l2", r.wing_l2)?;
    dict.set_item("wave_speed", r.wave_speed)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (lam=1.5, nu=0.015, t_horizon=0.4, nx=201, l_half=2.0))]
fn py_option_burgers_gamma_feedback<'py>(
    py: Python<'py>,
    lam: f64,
    nu: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if nx < 3 {
        return Err(PyValueError::new_err("nx must be >= 3"));
    }
    let r = option_pricing_game::solve_burgers_gamma_feedback(lam, nu, t_horizon, nx, l_half);
    let dict = PyDict::new(py);
    dict.set_item("x", r.x)?;
    dict.set_item("v", r.v)?;
    dict.set_item("max_grad", r.max_grad)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (phi0, a=1.0, h=0.25, gamma=1.0, dt=0.01, steps=600, target_phi=1.107, tol=0.02))]
fn py_option_landau_mpemba_relax<'py>(
    py: Python<'py>,
    phi0: f64,
    a: f64,
    h: f64,
    gamma: f64,
    dt: f64,
    steps: usize,
    target_phi: f64,
    tol: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (t_eq, final_phi) =
        option_pricing_game::landau_mpemba_relax(phi0, a, h, gamma, dt, steps, target_phi, tol);
    let dict = PyDict::new(py);
    dict.set_item("t_eq", t_eq)?;
    dict.set_item("final_phi", final_phi)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (g=2.0, hbar=0.1, m=1.0, omega=1.0, l_half=4.0, n_grid=512, t_horizon=2.0, dt=0.005))]
fn py_option_qho_gpe_market<'py>(
    py: Python<'py>,
    g: f64,
    hbar: f64,
    m: f64,
    omega: f64,
    l_half: f64,
    n_grid: usize,
    t_horizon: f64,
    dt: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::simulate_qho_gpe_market(
        g, hbar, m, omega, l_half, n_grid, t_horizon, dt,
    );
    let dict = PyDict::new(py);
    dict.set_item("peak_rho", r.peak_rho)?;
    dict.set_item("max_v", r.max_v)?;
    dict.set_item("e_hydro", r.e_hydro)?;
    dict.set_item("e_fisher", r.e_fisher)?;
    dict.set_item("e_impact", r.e_impact)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (tau_s=0.04, tau_sig=0.16, tau_coup=0.0, d_s=0.04, d_sig=0.01, d_coup=0.0, t_horizon=0.20, nx=201, l_half=2.0))]
fn py_option_coupled_lord_shulman<'py>(
    py: Python<'py>,
    tau_s: f64,
    tau_sig: f64,
    tau_coup: f64,
    d_s: f64,
    d_sig: f64,
    d_coup: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::solve_coupled_lord_shulman(
        tau_s, tau_sig, tau_coup, d_s, d_sig, d_coup, t_horizon, nx, l_half,
    )
    .ok_or_else(|| PyValueError::new_err("Non-hyperbolic coupled system"))?;
    let dict = PyDict::new(py);
    dict.set_item("c_minus", r.c_minus)?;
    dict.set_item("c_plus", r.c_plus)?;
    dict.set_item("max_leak_sigma", r.max_leak_sigma)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (w=0.5, eta=0.0, tau_s=0.04, tau_sig=0.16, tau_c=0.04, tau_int=0.02, d_s=0.04, d_sig=0.01, d_c=0.016, kappa0=1.6, gamma=0.5))]
fn py_option_ico_lord_shulman_nash<'py>(
    py: Python<'py>,
    w: f64,
    eta: f64,
    tau_s: f64,
    tau_sig: f64,
    tau_c: f64,
    tau_int: f64,
    d_s: f64,
    d_sig: f64,
    d_c: f64,
    kappa0: f64,
    gamma: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::ico_lord_shulman_and_nash(
        w, eta, tau_s, tau_sig, tau_c, tau_int, d_s, d_sig, d_c, kappa0, gamma,
    );
    let dict = PyDict::new(py);
    dict.set_item("hyperbolic", r.hyperbolic)?;
    dict.set_item("c_minus", r.c_minus)?;
    dict.set_item("c_plus", r.c_plus)?;
    dict.set_item("det_tq", r.det_tq)?;
    dict.set_item("k_eff", r.k_eff)?;
    dict.set_item("p1_minor", r.p1_minor)?;
    dict.set_item("q1_minor", r.q1_minor)?;
    dict.set_item("interior_gr_pos", r.interior_gr_pos)?;
    dict.set_item("p_star", r.p_star.to_vec())?;
    dict.set_item("q_star", r.q_star.to_vec())?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (c_weights, alphas, lam=2.0, nu=0.015, t=0.4, nx=201, l_half=2.0))]
fn py_option_cole_hopf_burgers<'py>(
    py: Python<'py>,
    c_weights: Vec<f64>,
    alphas: Vec<f64>,
    lam: f64,
    nu: f64,
    t: f64,
    nx: usize,
    l_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if c_weights.len() != alphas.len() || c_weights.is_empty() {
        return Err(PyValueError::new_err("c_weights and alphas must have matching non-zero length"));
    }
    let r = option_pricing_game::cole_hopf_burgers_multi_shock(&c_weights, &alphas, lam, nu, t, nx, l_half);
    let dict = PyDict::new(py);
    dict.set_item("x", r.x)?;
    dict.set_item("v", r.v)?;
    dict.set_item("tau_min", r.tau_min)?;
    dict.set_item("max_grad", r.max_grad)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (g=2.0, hbar=0.1, m=1.0, omega=1.0, l_half=4.0, n_grid=512, t_horizon=2.0, dt=0.01))]
fn py_option_qho_gpe_yoshida4<'py>(
    py: Python<'py>,
    g: f64,
    hbar: f64,
    m: f64,
    omega: f64,
    l_half: f64,
    n_grid: usize,
    t_horizon: f64,
    dt: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::simulate_qho_gpe_yoshida4(
        g, hbar, m, omega, l_half, n_grid, t_horizon, dt,
    );
    let dict = PyDict::new(py);
    dict.set_item("peak_rho", r.peak_rho)?;
    dict.set_item("max_v", r.max_v)?;
    dict.set_item("e_hydro", r.e_hydro)?;
    dict.set_item("e_fisher", r.e_fisher)?;
    dict.set_item("e_impact", r.e_impact)?;
    dict.set_item("l2_norm", r.l2_norm)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (tau_q=0.05, d=0.04, t_horizon=0.25, n_grid=256, l_half=2.0, wing_cutoff=0.45))]
fn py_option_lord_shulman_bateman_spectral<'py>(
    py: Python<'py>,
    tau_q: f64,
    d: f64,
    t_horizon: f64,
    n_grid: usize,
    l_half: f64,
    wing_cutoff: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::solve_lord_shulman_bateman_spectral(
        tau_q, d, t_horizon, n_grid, l_half, wing_cutoff,
    );
    let dict = PyDict::new(py);
    dict.set_item("wing_l2", r.wing_l2)?;
    dict.set_item("l2_norm", r.l2_norm)?;
    dict.set_item("underdamped_modes", r.underdamped_modes)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (amp=1.5, vel=0.5, t=0.3, n_grid=1024, l_half=12.0))]
fn py_option_akns_nls_soliton<'py>(
    py: Python<'py>,
    amp: f64,
    vel: f64,
    t: f64,
    n_grid: usize,
    l_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::akns_nls_bright_soliton(amp, vel, t, n_grid, l_half);
    let dict = PyDict::new(py);
    dict.set_item("peak_rho", r.peak_rho)?;
    dict.set_item("l2_norm", r.l2_norm)?;
    dict.set_item("velocity", r.velocity)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (s0=100.0, k1=90.0, k2=100.0, k3=110.0, r=0.10, t_horizon=0.25, sigma_min=0.15, sigma_max=0.25, ns=241, s_max=200.0))]
fn py_option_uvm_bsb_butterfly<'py>(
    py: Python<'py>,
    s0: f64,
    k1: f64,
    k2: f64,
    k3: f64,
    r: f64,
    t_horizon: f64,
    sigma_min: f64,
    sigma_max: f64,
    ns: usize,
    s_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::solve_uvm_bsb_butterfly(
        s0, k1, k2, k3, r, t_horizon, sigma_min, sigma_max, ns, s_max,
    );
    let dict = PyDict::new(py);
    dict.set_item("bid_price", res.bid_price)?;
    dict.set_item("ask_price", res.ask_price)?;
    dict.set_item("constant_vol_price", res.constant_vol_price)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (sigma=0.2, s=100.0, rho=0.1, gamma=0.02))]
fn py_option_frey_stremme_check<'py>(
    py: Python<'py>,
    sigma: f64,
    s: f64,
    rho: f64,
    gamma: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::frey_stremme_ellipticity_check(sigma, s, rho, gamma);
    let dict = PyDict::new(py);
    dict.set_item("rho_s_gamma", res.rho_s_gamma)?;
    dict.set_item("sigma_eff", res.sigma_eff)?;
    dict.set_item("f_prime", res.f_prime)?;
    dict.set_item("is_elliptic", res.is_elliptic)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (t_b=0.1, t_c=0.42, t_h=1.3))]
fn py_option_lu_raz_mpemba<'py>(
    py: Python<'py>,
    t_b: f64,
    t_c: f64,
    t_h: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::lu_raz_2017_mpemba_check(t_b, t_c, t_h);
    let dict = PyDict::new(py);
    dict.set_item("lambda2", res.lambda2)?;
    dict.set_item("lambda3", res.lambda3)?;
    dict.set_item("abs_a2_hot", res.abs_a2_hot)?;
    dict.set_item("abs_a2_cold", res.abs_a2_cold)?;
    dict.set_item("mpemba_criteria_met", res.mpemba_criteria_met)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (hbar=1.0, omega=1.0, alpha=1.0, w0=1.0, n_grid=2001, r_half=10.0))]
fn py_option_ahn2018_qho_mixture<'py>(
    py: Python<'py>,
    hbar: f64,
    omega: f64,
    alpha: f64,
    w0: f64,
    n_grid: usize,
    r_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::ahn2018_qho_return_mixture(hbar, omega, alpha, w0, n_grid, r_half);
    let dict = PyDict::new(py);
    dict.set_item("psi0_zero", res.psi0_zero)?;
    dict.set_item("e0", res.e0)?;
    dict.set_item("e1", res.e1)?;
    dict.set_item("l2_norm", res.l2_norm)?;
    dict.set_item("second_moment", res.second_moment)?;
    dict.set_item("excess_kurtosis", res.excess_kurtosis)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_option_benchmark_vs_bs<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::benchmark_against_black_scholes();
    let d = PyDict::new(py);
    d.set_item("bs_butterfly_sig_min", r.bs_butterfly_sig_min)?;
    d.set_item("bs_butterfly_sig_mid", r.bs_butterfly_sig_mid)?;
    d.set_item("bs_butterfly_sig_max", r.bs_butterfly_sig_max)?;
    d.set_item("uvm_butterfly_bid", r.uvm_butterfly_bid)?;
    d.set_item("uvm_butterfly_ask", r.uvm_butterfly_ask)?;
    d.set_item("uvm_butterfly_ms", r.uvm_butterfly_ms)?;
    d.set_item("bs_parabolic_wing_l2", r.bs_parabolic_wing_l2)?;
    d.set_item("ls_hyperbolic_wing_l2", r.ls_hyperbolic_wing_l2)?;
    d.set_item("ls_bateman_spectral_wing_l2", r.ls_bateman_spectral_wing_l2)?;
    d.set_item("ls_parabolic_ms", r.ls_parabolic_ms)?;
    d.set_item("ls_bateman_spectral_ms", r.ls_bateman_spectral_ms)?;
    d.set_item("bs_call_sigma20", r.bs_call_sigma20)?;
    d.set_item("bs_call_frey_stremme_sigma25", r.bs_call_frey_stremme_sigma25)?;
    d.set_item("burgers_linear_max_grad", r.burgers_linear_max_grad)?;
    d.set_item("burgers_nonlinear_max_grad", r.burgers_nonlinear_max_grad)?;
    d.set_item("bs_gaussian_kurtosis", r.bs_gaussian_kurtosis)?;
    d.set_item("ahn_qho_mixed_kurtosis", r.ahn_qho_mixed_kurtosis)?;
    d.set_item("yoshida4_qho_gpe_ms", r.yoshida4_qho_gpe_ms)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_option_fit_dual_schubert_qho<'py>(
    py: Python<'py>,
    r_grid: Vec<f64>,
    rho_ref: Vec<f64>,
) -> PyResult<Bound<'py, PyDict>> {
    if r_grid.len() != rho_ref.len() || r_grid.len() < 3 {
        return Err(PyValueError::new_err("r_grid and rho_ref must have matching length >= 3"));
    }
    let res = option_pricing_game::fit_dual_schubert_qho_return_distribution(&r_grid, &rho_ref);
    let d = PyDict::new(py);
    d.set_item("w0_fit", res.w0_fit)?;
    d.set_item("w2_fit", res.w2_fit)?;
    d.set_item("alpha_fit", res.alpha_fit)?;
    d.set_item("fit_l2_err", res.fit_l2_err)?;
    d.set_item("excess_kurtosis", res.excess_kurtosis)?;
    d.set_item("min_excited_density", res.min_excited_density)?;
    d.set_item("min_dual_schubert_density", res.min_dual_schubert_density)?;
    d.set_item("qfim_channel_sum", res.qfim_channel_sum)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (shock_amplitude=1.8))]
fn py_option_gddf_vs_lord_shulman<'py>(
    py: Python<'py>,
    shock_amplitude: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::gddf_tem_vs_lord_shulman_flux_audit(shock_amplitude);
    let d = PyDict::new(py);
    d.set_item("ls_max_flux_ratio", res.ls_max_flux_ratio)?;
    d.set_item("gddf_max_flux_ratio", res.gddf_max_flux_ratio)?;
    d.set_item("min_plucker_channel_product", res.min_plucker_channel_product)?;
    d.set_item("ls_exceeds_ballistic_ceiling", res.ls_exceeds_ballistic_ceiling)?;
    d.set_item("gddf_respects_ceiling", res.gddf_respects_ceiling)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (tau_q=0.05, d=0.04, q_max=1.0, shock_amp=2.0, t_horizon=0.15, nx=201, l_half=2.0))]
fn py_option_gddf_tem_pde<'py>(
    py: Python<'py>,
    tau_q: f64,
    d: f64,
    q_max: f64,
    shock_amp: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::solve_gddf_tem_plucker_market_pde(
        tau_q, d, q_max, shock_amp, t_horizon, nx, l_half,
    );
    let dict = PyDict::new(py);
    dict.set_item("ls_max_flux_ratio", r.ls_max_flux_ratio)?;
    dict.set_item("gddf_max_flux_ratio", r.gddf_max_flux_ratio)?;
    dict.set_item("min_plucker_product", r.min_plucker_product)?;
    dict.set_item("gddf_wing_l2", r.gddf_wing_l2)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (tau_q_true=0.05, d_true=0.04, t_horizon=0.30, nx=161, l_half=2.0))]
fn py_option_g_shp_osid_recovery<'py>(
    py: Python<'py>,
    tau_q_true: f64,
    d_true: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::g_shp_osid_market_pde_recovery(
        tau_q_true, d_true, t_horizon, nx, l_half,
    );
    let dict = PyDict::new(py);
    dict.set_item("tau_q_est", r.tau_q_est)?;
    dict.set_item("d_est", r.d_est)?;
    dict.set_item("tau_q_rel_err", r.tau_q_rel_err)?;
    dict.set_item("d_rel_err", r.d_rel_err)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (s0=100.0, k1=90.0, k2=100.0, k3=110.0, r=0.10, t_horizon=0.25, sigma_min=0.15, sigma_max=0.25, ns=481, nt=200, s_max=200.0))]
fn py_option_uvm_bsb_butterfly_cn<'py>(
    py: Python<'py>,
    s0: f64,
    k1: f64,
    k2: f64,
    k3: f64,
    r: f64,
    t_horizon: f64,
    sigma_min: f64,
    sigma_max: f64,
    ns: usize,
    nt: usize,
    s_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::solve_uvm_bsb_butterfly_cn(
        s0, k1, k2, k3, r, t_horizon, sigma_min, sigma_max, ns, nt, s_max,
    );
    let dict = PyDict::new(py);
    dict.set_item("bid_price", res.bid_price)?;
    dict.set_item("ask_price", res.ask_price)?;
    dict.set_item("constant_vol_price", res.constant_vol_price)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (s0=100.0, k_strike=100.0, r=0.05, t_horizon=0.5, sigma_min=0.15, sigma_max=0.30, ns=201, nt=100, s_max=200.0))]
fn py_option_american_put_uvm<'py>(
    py: Python<'py>,
    s0: f64,
    k_strike: f64,
    r: f64,
    t_horizon: f64,
    sigma_min: f64,
    sigma_max: f64,
    ns: usize,
    nt: usize,
    s_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::solve_american_put_uvm_cn(
        s0, k_strike, r, t_horizon, sigma_min, sigma_max, ns, nt, s_max,
    );
    let dict = PyDict::new(py);
    dict.set_item("bid_price", res.bid_price)?;
    dict.set_item("ask_price", res.ask_price)?;
    dict.set_item("constant_vol_price", res.constant_vol_price)?;
    dict.set_item("intrinsic_value", res.intrinsic_value)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (s1_0=100.0, s2_0=100.0, k_strike=0.0, r=0.04, t_horizon=0.25, sigma1=0.20, sigma2=0.25, rho_min=-0.5, rho_max=0.5, n_grid=31, s_max=200.0))]
fn py_option_uvm_2d_spread<'py>(
    py: Python<'py>,
    s1_0: f64,
    s2_0: f64,
    k_strike: f64,
    r: f64,
    t_horizon: f64,
    sigma1: f64,
    sigma2: f64,
    rho_min: f64,
    rho_max: f64,
    n_grid: usize,
    s_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::solve_uvm_2d_spread_option(
        s1_0, s2_0, k_strike, r, t_horizon, sigma1, sigma2, rho_min, rho_max, n_grid, s_max,
    );
    let dict = PyDict::new(py);
    dict.set_item("bid_price", res.bid_price)?;
    dict.set_item("ask_price", res.ask_price)?;
    dict.set_item("mid_corr_price", res.mid_corr_price)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (s0=100.0, r_rate=0.04, t_horizon=0.25, w0=0.85, alpha=4.0, strikes=vec![85.0, 100.0, 115.0]))]
fn py_option_qho_implied_smile<'py>(
    py: Python<'py>,
    s0: f64,
    r_rate: f64,
    t_horizon: f64,
    w0: f64,
    alpha: f64,
    strikes: Vec<f64>,
) -> PyResult<Bound<'py, PyDict>> {
    let res = option_pricing_game::qho_implied_vol_smile(s0, r_rate, t_horizon, w0, alpha, &strikes);
    let dict = PyDict::new(py);
    dict.set_item("strikes", res.strikes)?;
    dict.set_item("call_prices", res.call_prices)?;
    dict.set_item("implied_vols", res.implied_vols)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (vol_obs, f_gate=0.7, v0=0.20, sigma_min=0.08, sigma_max=0.60))]
fn py_option_mlgru_jeffrey_filter<'py>(
    py: Python<'py>,
    vol_obs: Vec<f64>,
    f_gate: f64,
    v0: f64,
    sigma_min: f64,
    sigma_max: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::mlgru_jeffrey_regime_filter(
        &vol_obs, f_gate, v0, sigma_min, sigma_max,
    );
    let d = PyDict::new(py);
    d.set_item("filtered_vols", r.filtered_vols)?;
    d.set_item("final_vol", r.final_vol)?;
    d.set_item("bounds_preserved", r.bounds_preserved)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (s0=100.0, r_rate=0.04, t_horizon=0.25, w0=0.85, alpha=4.0, coarse_strikes=vec![80.0, 90.0, 100.0, 110.0, 120.0], fine_strikes=vec![80.0, 85.0, 90.0, 95.0, 100.0, 105.0, 110.0, 115.0, 120.0]))]
fn py_option_ncm_multiscale_surface<'py>(
    py: Python<'py>,
    s0: f64,
    r_rate: f64,
    t_horizon: f64,
    w0: f64,
    alpha: f64,
    coarse_strikes: Vec<f64>,
    fine_strikes: Vec<f64>,
) -> PyResult<Bound<'py, PyDict>> {
    let r = option_pricing_game::ncm_coarse_to_fine_option_surface(
        s0, r_rate, t_horizon, w0, alpha, &coarse_strikes, &fine_strikes,
    );
    let d = PyDict::new(py);
    d.set_item("coarse_prices", r.coarse_prices)?;
    d.set_item("fine_strikes", r.fine_strikes)?;
    d.set_item("fine_prices", r.fine_prices)?;
    d.set_item("vrc_convexity_ok", r.vrc_convexity_ok)?;
    d.set_item("min_butterfly_spread", r.min_butterfly_spread)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_causal_do_robust_portfolio<'py>(
    py: Python<'py>,
    returns_obs: Vec<f64>,
    returns_do: Vec<f64>,
    n_assets: usize,
    n_scenarios: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let r = quantum_minimax::solve_causal_do_robust_portfolio(
        &returns_obs, &returns_do, n_assets, n_scenarios,
    )
    .ok_or_else(|| PyValueError::new_err("Causal do() robust portfolio failed"))?;
    let d = PyDict::new(py);
    d.set_item("jev_worst_case_return", r.jev_worst_case_return)?;
    d.set_item("do_worst_case_return", r.do_worst_case_return)?;
    d.set_item("do_weights", r.do_weights)?;
    d.set_item("jev_weights", r.jev_weights)?;
    d.set_item("causal_gap", r.causal_gap)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, m, n, tol=1e-9))]
fn py_std_nash_support_enum<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    m: usize,
    n: usize,
    tol: f64,
) -> PyResult<Bound<'py, PyList>> {
    if a.len() != m * n || b.len() != m * n {
        return Err(PyValueError::new_err("a and b must have length m * n"));
    }
    let eqs = nash_equilibrium::std_nash_support_enumeration(&a, &b, m, n, tol);
    let out = PyList::empty(py);
    for eq in eqs {
        let d = PyDict::new(py);
        d.set_item("s1", eq.s1)?;
        d.set_item("s2", eq.s2)?;
        d.set_item("x", eq.x)?;
        d.set_item("y", eq.y)?;
        d.set_item("u", eq.u)?;
        d.set_item("v", eq.v)?;
        d.set_item("max_dev_regret", eq.max_dev_regret)?;
        out.append(d)?;
    }
    Ok(out)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, m, n, init_drop=0, tol=1e-12))]
fn py_std_nash_lemke_howson<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    m: usize,
    n: usize,
    init_drop: usize,
    tol: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if a.len() != m * n || b.len() != m * n {
        return Err(PyValueError::new_err("a and b must have length m * n"));
    }
    let eq = nash_equilibrium::std_nash_lemke_howson(&a, &b, m, n, init_drop, tol)
        .ok_or_else(|| PyValueError::new_err("Lemke-Howson failed to converge"))?;
    let d = PyDict::new(py);
    d.set_item("s1", eq.s1)?;
    d.set_item("s2", eq.s2)?;
    d.set_item("x", eq.x)?;
    d.set_item("y", eq.y)?;
    d.set_item("u", eq.u)?;
    d.set_item("v", eq.v)?;
    d.set_item("max_dev_regret", eq.max_dev_regret)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, m, n, iters=5000))]
fn py_std_nash_fictitious_play<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    m: usize,
    n: usize,
    iters: usize,
) -> PyResult<Bound<'py, PyDict>> {
    if a.len() != m * n || b.len() != m * n {
        return Err(PyValueError::new_err("a and b must have length m * n"));
    }
    let eq = nash_equilibrium::std_nash_fictitious_play(&a, &b, m, n, iters);
    let d = PyDict::new(py);
    d.set_item("x", eq.x)?;
    d.set_item("y", eq.y)?;
    d.set_item("u", eq.u)?;
    d.set_item("v", eq.v)?;
    d.set_item("max_dev_regret", eq.max_dev_regret)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_pareto_frontier_2d<'py>(
    py: Python<'py>,
    points: Vec<[f64; 2]>,
) -> PyResult<Bound<'py, PyDict>> {
    let res = pareto_optimality::pareto_frontier_2d_sweep(&points);
    let d = PyDict::new(py);
    d.set_item("frontier_indices", res.frontier_indices)?;
    d.set_item("frontier_points", res.frontier_points)?;
    d.set_item("sweep_comparisons", res.sweep_comparisons)?;
    d.set_item("naive_comparisons", res.naive_comparisons)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, m, n, d1=0.0, d2=0.0))]
fn py_bimatrix_nash_pareto_audit<'py>(
    py: Python<'py>,
    a: Vec<f64>,
    b: Vec<f64>,
    m: usize,
    n: usize,
    d1: f64,
    d2: f64,
) -> PyResult<Bound<'py, PyDict>> {
    if a.len() != m * n || b.len() != m * n {
        return Err(PyValueError::new_err("a and b must have length m * n"));
    }
    let res = pareto_optimality::bimatrix_nash_pareto_audit(&a, &b, m, n, d1, d2);
    let d = PyDict::new(py);
    d.set_item("num_equilibria", res.num_equilibria)?;
    d.set_item("ne_payoffs", res.ne_payoffs)?;
    d.set_item("ne_is_pareto_optimal", res.ne_is_pareto_optimal)?;
    d.set_item("pareto_frontier", res.pareto_frontier)?;
    d.set_item("max_total_welfare", res.max_total_welfare)?;
    d.set_item("worst_ne_welfare", res.worst_ne_welfare)?;
    d.set_item("best_ne_welfare", res.best_ne_welfare)?;
    d.set_item("price_of_anarchy", res.price_of_anarchy)?;
    d.set_item("price_of_stability", res.price_of_stability)?;
    d.set_item("nbs_payoff", res.nbs_payoff.to_vec())?;
    d.set_item("nbs_product", res.nbs_product)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (gamma_ent=1.5707963267948966))]
fn py_ewl_quantum_pd_pareto<'py>(
    py: Python<'py>,
    gamma_ent: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = pareto_optimality::ewl_quantum_pd_pareto_game(gamma_ent);
    let d = PyDict::new(py);
    d.set_item("gamma_ent", res.gamma_ent)?;
    d.set_item("sin_sq_gamma", res.sin_sq_gamma)?;
    d.set_item("payoff_qq", res.payoff_qq.to_vec())?;
    d.set_item("payoff_dq_defector", res.payoff_dq_defector)?;
    d.set_item("q_is_nash", res.q_is_nash)?;
    d.set_item("escapes_classical_trap", res.escapes_classical_trap)?;
    d.set_item("poa", res.poa)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_zero_sum_primal_dual_lp<'py>(
    py: Python<'py>,
    c_mat: Vec<f64>,
    m: usize,
    n: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let res = quantum_minimax::solve_zero_sum_primal_dual_lp(&c_mat, m, n)
        .ok_or_else(|| PyValueError::new_err("Zero-sum LP failed to converge"))?;
    let d = PyDict::new(py);
    d.set_item("p", res.p)?;
    d.set_item("q", res.q)?;
    d.set_item("primal_val", res.primal_val)?;
    d.set_item("dual_val", res.dual_val)?;
    d.set_item("duality_gap", res.duality_gap)?;
    d.set_item("pivots", res.pivots)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_yao_principle_audit<'py>(
    py: Python<'py>,
    c_mat: Vec<f64>,
    m: usize,
    n: usize,
    p_rand: Vec<f64>,
    q_dist: Vec<f64>,
) -> PyResult<Bound<'py, PyDict>> {
    let res = quantum_minimax::yao_principle_audit(&c_mat, m, n, &p_rand, &q_dist)
        .ok_or_else(|| PyValueError::new_err("Yao principle audit failed"))?;
    let d = PyDict::new(py);
    d.set_item("best_det_against_q", res.best_det_against_q)?;
    d.set_item("bilinear_expected", res.bilinear_expected)?;
    d.set_item("worst_input_for_p", res.worst_input_for_p)?;
    d.set_item("minimax_v_star", res.minimax_v_star)?;
    d.set_item("yao_inequality_holds", res.yao_inequality_holds)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (a, b, c, d, theta_helstrom=1.5707963267948966))]
fn py_grassmannian_quantum_minimax_2x2<'py>(
    py: Python<'py>,
    a: f64,
    b: f64,
    c: f64,
    d: f64,
    theta_helstrom: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = quantum_minimax::grassmannian_quantum_minimax_2x2(a, b, c, d, theta_helstrom)
        .ok_or_else(|| PyValueError::new_err("Quantum minimax LP failed"))?;
    let dict = PyDict::new(py);
    dict.set_item("w_star", res.w_star)?;
    dict.set_item("q_star", res.q_star)?;
    dict.set_item("trace_v_star", res.trace_v_star)?;
    dict.set_item("lp_duality_gap", res.lp_duality_gap)?;
    dict.set_item("helstrom_error", res.helstrom_error)?;
    Ok(dict)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_general_lp_solve<'py>(
    py: Python<'py>,
    c_obj: Vec<f64>,
    a_ub: Vec<f64>,
    b_ub: Vec<f64>,
    m_con: usize,
    n_var: usize,
) -> PyResult<Bound<'py, PyDict>> {
    let res = quantum_minimax::solve_general_standard_lp(&c_obj, &a_ub, &b_ub, m_con, n_var)
        .ok_or_else(|| PyValueError::new_err("General LP failed to converge"))?;
    let d = PyDict::new(py);
    d.set_item("x", res.x)?;
    d.set_item("dual_shadow", res.dual_shadow)?;
    d.set_item("primal_obj", res.primal_obj)?;
    d.set_item("dual_obj", res.dual_obj)?;
    d.set_item("duality_gap", res.duality_gap)?;
    d.set_item("pivots", res.pivots)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (returns_mat, n_assets, n_scenarios, backend="simplex_lp"))]
fn py_robust_portfolio_minimax<'py>(
    py: Python<'py>,
    returns_mat: Vec<f64>,
    n_assets: usize,
    n_scenarios: usize,
    backend: &str,
) -> PyResult<Bound<'py, PyDict>> {
    let res = match backend {
        "grassmannian_plucker" => quantum_minimax::solve_robust_portfolio_minimax(
            &returns_mat,
            n_assets,
            n_scenarios,
            &quantum_minimax::GrassmannianPluckerSolver,
        ),
        _ => quantum_minimax::solve_robust_portfolio_minimax(
            &returns_mat,
            n_assets,
            n_scenarios,
            &quantum_minimax::SimplexLpSolver,
        ),
    }
    .ok_or_else(|| PyValueError::new_err("Robust portfolio minimax failed"))?;
    let d = PyDict::new(py);
    d.set_item("weights", res.weights)?;
    d.set_item("scenario_mix", res.scenario_mix)?;
    d.set_item("worst_case_return", res.worst_case_return)?;
    d.set_item("duality_gap", res.duality_gap)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (c_mat, n, theta_helstrom=1.5707963267948966))]
fn py_grassmannian_quantum_minimax_nxn<'py>(
    py: Python<'py>,
    c_mat: Vec<f64>,
    n: usize,
    theta_helstrom: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let res = quantum_minimax::grassmannian_quantum_minimax_nxn(&c_mat, n, theta_helstrom)
        .ok_or_else(|| PyValueError::new_err("N x N quantum minimax LP failed"))?;
    let d = PyDict::new(py);
    d.set_item("w_star", res.w_star)?;
    d.set_item("q_star", res.q_star)?;
    d.set_item("trace_v_star", res.trace_v_star)?;
    d.set_item("lp_duality_gap", res.lp_duality_gap)?;
    d.set_item("helstrom_error", res.helstrom_error)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (features, eps=1e-3, lambda_dpp=1.0))]
fn py_slavnov_dpp_evaluate<'py>(
    py: Python<'py>,
    features: Vec<Vec<f64>>,
    eps: f64,
    lambda_dpp: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let eval = slavnov_dpp::evaluate_gram_dpp(&features, eps)
        .map_err(|e| PyValueError::new_err(format!("{e:?}")))?;
    let repulsion_grad: Vec<Vec<f64>> = eval
        .grad_features
        .iter()
        .map(|row| row.iter().map(|&g| -lambda_dpp * g).collect())
        .collect();
    let d = PyDict::new(py);
    d.set_item("log_det", eval.log_det)?;
    d.set_item("neg_lambda_log_det", -lambda_dpp * eval.log_det)?;
    d.set_item("grad_log_det", eval.grad_features)?;
    d.set_item("repulsion_grad", repulsion_grad)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (features, select_k, eps=1e-3))]
fn py_slavnov_dpp_greedy_select<'py>(
    py: Python<'py>,
    features: Vec<Vec<f64>>,
    select_k: usize,
    eps: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (selected_indices, final_log_det) = slavnov_dpp::greedy_dpp_select(&features, select_k, eps)
        .map_err(|e| PyValueError::new_err(format!("{e:?}")))?;
    let d = PyDict::new(py);
    d.set_item("selected_indices", selected_indices)?;
    d.set_item("final_log_det", final_log_det)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (params_json=""))]
fn py_soliton_bus_simulate(params_json: &str) -> PyResult<String> {
    let params = soliton_bus_arch::SolitonBusParams::from_json_loose(params_json);
    let snap = soliton_bus_arch::simulate_soliton_bus(&params)
        .map_err(|e| pyo3::exceptions::PyValueError::new_err(e))?;
    Ok(snap.to_json())
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_oam_and_noisy_osid_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let o = phase_retrieval::run_oam_and_noisy_osid_audit();
    let d = PyDict::new(py);
    d.set_item("noisy_tie_fd_err", o.noisy_tie_fd_err)?;
    d.set_item("noisy_tie_osid_err", o.noisy_tie_osid_err)?;
    d.set_item("noisy_tie_osid_gain", o.noisy_tie_osid_gain)?;
    d.set_item("noisy_igpe_fd_err", o.noisy_igpe_fd_err)?;
    d.set_item("noisy_igpe_osid_err", o.noisy_igpe_osid_err)?;
    d.set_item("noisy_igpe_osid_gain", o.noisy_igpe_osid_gain)?;
    d.set_item("oam_tie_signed_err_pos2", o.oam_tie_signed_err_pos2)?;
    d.set_item("oam_tie_signed_err_neg2", o.oam_tie_signed_err_neg2)?;
    d.set_item("oam_holo_max_charge_err", o.oam_holo_max_charge_err)?;
    d.set_item("oam_holo_all_7_exact", o.oam_holo_all_7_exact)?;
    d.set_item("oam_mplc_max_modal_err", o.oam_mplc_max_modal_err)?;
    d.set_item("oam_qfim_l1", o.oam_qfim_l1)?;
    d.set_item("oam_qfim_l3", o.oam_qfim_l3)?;
    d.set_item("oam_qfim_l5", o.oam_qfim_l5)?;
    d.set_item("oam_qfim_max_rel_err", o.oam_qfim_max_rel_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_phase_retrieval_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = phase_retrieval::run_phase_retrieval_audit();
    let d = PyDict::new(py);
    d.set_item("blaschke_mag_diff", a.blaschke_mag_diff)?;
    d.set_item("blaschke_phase_diff_rad", a.blaschke_phase_diff_rad)?;
    d.set_item("kk_rc_phase_err_rad", a.kk_rc_phase_err_rad)?;
    d.set_item("tie_madelung_max_err", a.tie_madelung_max_err)?;
    d.set_item("gs_time_mag_err", a.gs_time_mag_err)?;
    d.set_item("gs_freq_mag_err", a.gs_freq_mag_err)?;
    d.set_item("gs_aligned_field_err", a.gs_aligned_field_err)?;
    d.set_item("gs_iters", a.gs_iters)?;
    d.set_item("spider_max_phase_err_rad", a.spider_max_phase_err_rad)?;
    d.set_item("homodyne_iq_max_phase_err_rad", a.homodyne_iq_max_phase_err_rad)?;
    d.set_item("homodyne_distinguishes_sign", a.homodyne_distinguishes_sign)?;
    d.set_item("igpe_potential_max_err", a.igpe_potential_max_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_cpml_3d_benchmark<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let b = stratton_chu_fdtd::run_cpml_3d_benchmark();
    let d = PyDict::new(py);
    d.set_item("pec_reflection_db", b.pec_reflection_db)?;
    d.set_item("cpml_reflection_db", b.cpml_reflection_db)?;
    d.set_item("cpml_improvement_db", b.cpml_improvement_db)?;
    d.set_item("exact_ratio_16ppw", b.exact_ratio_16ppw)?;
    d.set_item("cpml_16ppw_ratio", b.cpml_16ppw_ratio)?;
    d.set_item("cpml_16ppw_rel_err", b.cpml_16ppw_rel_err)?;
    d.set_item("cpml_16ppw_far_klein", b.cpml_16ppw_far_klein)?;
    d.set_item("cpml_16ppw_far_ez_over_norm", b.cpml_16ppw_far_ez_over_norm)?;
    d.set_item("cpml_16ppw_vs_mur_err_reduction", b.cpml_16ppw_vs_mur_err_reduction)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_phase4_accuracy_perf_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = grassmannian_circuit_sim_ext::run_phase4_accuracy_perf_audit()
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("bdf2_steps", a.bdf2_steps)?;
    d.set_item("tr_bdf2_steps", a.tr_bdf2_steps)?;
    d.set_item("tr_bdf2_step_speedup", a.tr_bdf2_step_speedup)?;
    d.set_item("tr_bdf2_rel_err", a.tr_bdf2_rel_err)?;
    d.set_item("rtd_ndr_newton_max_res", a.rtd_ndr_newton_max_res)?;
    d.set_item("rtd_ndr_dc_settled_res", a.rtd_ndr_dc_settled_res)?;
    d.set_item("sparse_bridge_dim", a.sparse_bridge_dim)?;
    d.set_item("sparse_bridge_nnz", a.sparse_bridge_nnz)?;
    d.set_item("sparse_bridge_max_err", a.sparse_bridge_max_err)?;
    d.set_item("ac_rc_cutoff_hz", a.ac_rc_cutoff_hz)?;
    d.set_item("ac_rc_mag_db", a.ac_rc_mag_db)?;
    d.set_item("ac_rc_phase_deg", a.ac_rc_phase_deg)?;
    d.set_item("spice_sci_suffix_ok", a.spice_sci_suffix_ok)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_solve_spice_ac_netlist<'py>(
    py: Python<'py>,
    netlist: &str,
    freq_hz: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let nodes = grassmannian_circuit_sim_ext::solve_spice_ac_netlist(netlist, freq_hz)
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    for (k, v) in nodes {
        let pair = PyDict::new(py);
        pair.set_item("re", v.re)?;
        pair.set_item("im", v.im)?;
        pair.set_item("mag", v.norm_sq().sqrt())?;
        pair.set_item("phase_deg", v.im.atan2(v.re) * (180.0 / std::f64::consts::PI))?;
        d.set_item(k, pair)?;
    }
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_circuit_sim_phase23_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = grassmannian_circuit_sim_ext::run_circuit_sim_phase23_audit()
        .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("sparse_ladder_nodes", a.sparse_ladder_nodes)?;
    d.set_item("sparse_ladder_nnz", a.sparse_ladder_nnz)?;
    d.set_item("sparse_ladder_density", a.sparse_ladder_density)?;
    d.set_item("sparse_ladder_max_err", a.sparse_ladder_max_err)?;
    d.set_item("spice_subckt_vout_v", a.spice_subckt_vout_v)?;
    d.set_item("spice_subckt_calls", a.spice_subckt_calls)?;
    d.set_item("spice_caps_seen", a.spice_caps_seen)?;
    d.set_item("spice_inds_seen", a.spice_inds_seen)?;
    d.set_item("bdf2_rc_final_v", a.bdf2_rc_final_v)?;
    d.set_item("bdf2_rc_steps", a.bdf2_rc_steps)?;
    d.set_item("bdf2_rc_rel_err", a.bdf2_rc_rel_err)?;
    d.set_item("bdf2_rtd_ndr_final_v", a.bdf2_rtd_ndr_final_v)?;
    d.set_item("bdf2_rtd_ndr_stable", a.bdf2_rtd_ndr_stable)?;
    d.set_item("sparam_mzi_unitarity_err", a.sparam_mzi_unitarity_err)?;
    d.set_item("sparam_mzi_bar_t2", a.sparam_mzi_bar_t2)?;
    d.set_item("sparam_mzi_cross_t2", a.sparam_mzi_cross_t2)?;
    d.set_item("sparam_cnc_10m_net_t2", a.sparam_cnc_10m_net_t2)?;
    d.set_item("batch_qfim_evals", a.batch_qfim_evals)?;
    d.set_item("batch_qfim_max_residual", a.batch_qfim_max_residual)?;
    d.set_item("batch_qfim_max_value", a.batch_qfim_max_value)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_solve_spice_dc_netlist<'py>(
    py: Python<'py>,
    netlist: &str,
) -> PyResult<Bound<'py, PyDict>> {
    let (parsed, volts, csc) =
        grassmannian_circuit_sim_ext::solve_spice_dc_netlist(netlist)
            .map_err(PyValueError::new_err)?;
    let d = PyDict::new(py);
    let vd = PyDict::new(py);
    for (k, v) in volts {
        vd.set_item(k, v)?;
    }
    d.set_item("analysis", parsed.analysis)?;
    d.set_item("num_nodes", parsed.num_nodes)?;
    d.set_item("subckt_calls", parsed.subckt_calls)?;
    d.set_item("nnz", csc.nnz())?;
    d.set_item("nodes", vd)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_stratton_chu_fdtd_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = stratton_chu_fdtd::run_stratton_chu_fdtd_audit();
    let d = PyDict::new(py);
    d.set_item("stratton_chu_e_dot_s", a.stratton_chu_e_dot_s)?;
    d.set_item("stratton_chu_h_dot_s", a.stratton_chu_h_dot_s)?;
    d.set_item("stratton_chu_js_normal", a.stratton_chu_js_normal)?;
    d.set_item("stratton_chu_ms_normal", a.stratton_chu_ms_normal)?;
    d.set_item("love_equivalence_err", a.love_equivalence_err)?;
    d.set_item("rad_klein_quadric_c", a.rad_klein_quadric_c)?;
    d.set_item("rad_lorentz_i1", a.rad_lorentz_i1)?;
    d.set_item("rad_poynting_over_cu", a.rad_poynting_over_cu)?;
    d.set_item("parallel_eb_klein_quadric_c", a.parallel_eb_klein_quadric_c)?;
    d.set_item("static_b_klein_quadric_c", a.static_b_klein_quadric_c)?;
    d.set_item("static_b_lorentz_i1", a.static_b_lorentz_i1)?;
    d.set_item("static_e_klein_quadric_c", a.static_e_klein_quadric_c)?;
    d.set_item("static_e_lorentz_i1", a.static_e_lorentz_i1)?;
    d.set_item("si_eps0", a.si_eps0)?;
    d.set_item("si_z0_ohm", a.si_z0_ohm)?;
    d.set_item("si_h0_a_per_m", a.si_h0_a_per_m)?;
    d.set_item("si_poynting_inst_w_m2", a.si_poynting_inst_w_m2)?;
    d.set_item("si_energy_density_j_m3", a.si_energy_density_j_m3)?;
    d.set_item("si_flux_speed_rel_err", a.si_flux_speed_rel_err)?;
    d.set_item("fr4_bateman_damp_1ps", a.fr4_bateman_damp_1ps)?;
    d.set_item("bateman_semigroup_err", a.bateman_semigroup_err)?;
    d.set_item("bateman_lossless_err", a.bateman_lossless_err)?;
    d.set_item("fdtd_courant_1d", a.fdtd_courant_1d)?;
    d.set_item("fdtd_courant_3d_cubic_ratio", a.fdtd_courant_3d_cubic_ratio)?;
    d.set_item("fdtd_cfl_3d_max_s1d", a.fdtd_cfl_3d_max_s1d)?;
    d.set_item("lossless_initial_energy", a.lossless_initial_energy)?;
    d.set_item("lossless_final_energy", a.lossless_final_energy)?;
    d.set_item("lossless_energy_rel_drift", a.lossless_energy_rel_drift)?;
    d.set_item("lossy_initial_energy", a.lossy_initial_energy)?;
    d.set_item("lossy_final_energy", a.lossy_final_energy)?;
    d.set_item("lossy_energy_ratio", a.lossy_energy_ratio)?;
    d.set_item("lossy_analytic_env_ratio", a.lossy_analytic_env_ratio)?;
    d.set_item("fdtd_energy_nonincreasing", a.fdtd_energy_nonincreasing)?;
    d.set_item("magic_courant_pulse_err", a.magic_courant_pulse_err)?;
    d.set_item("yee_vp_err_ppw16", a.yee_vp_err_ppw16)?;
    d.set_item("yee_vp_err_ppw32", a.yee_vp_err_ppw32)?;
    d.set_item("yee_dispersion_order_ratio", a.yee_dispersion_order_ratio)?;
    d.set_item("hertzian_e_rel_err_n8", a.hertzian_e_rel_err_n8)?;
    d.set_item("hertzian_h_rel_err_n8", a.hertzian_h_rel_err_n8)?;
    d.set_item("hertzian_e_rel_err_n16", a.hertzian_e_rel_err_n16)?;
    d.set_item("hertzian_h_rel_err_n16", a.hertzian_h_rel_err_n16)?;
    d.set_item("hertzian_e_convergence_ratio", a.hertzian_e_convergence_ratio)?;
    d.set_item("hertzian_far_klein_quadric_eq", a.hertzian_far_klein_quadric_eq)?;
    d.set_item("hertzian_near_e_err_n16", a.hertzian_near_e_err_n16)?;
    d.set_item("nffft_3d_lossless_energy", a.nffft_3d_lossless_energy)?;
    d.set_item("nffft_3d_lossy_energy", a.nffft_3d_lossy_energy)?;
    d.set_item("nffft_3d_near_klein_max", a.nffft_3d_near_klein_max)?;
    d.set_item("nffft_3d_far_klein_eq", a.nffft_3d_far_klein_eq)?;
    d.set_item("nffft_3d_far_ez_over_norm", a.nffft_3d_far_ez_over_norm)?;
    d.set_item("nffft_3d_far_axis_over_eq", a.nffft_3d_far_axis_over_eq)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_turner_model_19_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = turner_model_19::run_turner_model_19_audit();
    let d = PyDict::new(py);
    d.set_item("fk_vs_rs_mean_err", a.fk_vs_rs_mean_err)?;
    d.set_item("rs1_zero", a.rs1_zero)?;
    d.set_item("rs1_pi_div_6", a.rs1_pi_div_6)?;
    d.set_item("rs1_pi_div_4", a.rs1_pi_div_4)?;
    d.set_item("rs1_pi_div_3", a.rs1_pi_div_3)?;
    d.set_item("rs1_grazing_abs", a.rs1_grazing_abs)?;
    d.set_item("fk_pi_div_3", a.fk_pi_div_3)?;
    d.set_item("fk_grazing", a.fk_grazing)?;
    d.set_item("fk_vs_rs1_rel_pi_div_6", a.fk_vs_rs1_rel_pi_div_6)?;
    d.set_item("fk_vs_rs1_rel_pi_div_4", a.fk_vs_rs1_rel_pi_div_4)?;
    d.set_item("fk_vs_rs1_rel_pi_div_3", a.fk_vs_rs1_rel_pi_div_3)?;
    d.set_item("tan_sq_identity_max_err", a.tan_sq_identity_max_err)?;
    d.set_item("chiral_slip_0", a.chiral_slip_0)?;
    d.set_item("chiral_slip_pi_div_4", a.chiral_slip_pi_div_4)?;
    d.set_item("chiral_slip_pi_div_2", a.chiral_slip_pi_div_2)?;
    d.set_item("chiral_slip_3pi_div_4", a.chiral_slip_3pi_div_4)?;
    d.set_item("chiral_slip_pi", a.chiral_slip_pi)?;
    d.set_item("chiral_complement_err", a.chiral_complement_err)?;
    d.set_item("ddf_visibility_0p6", a.ddf_visibility_0p6)?;
    d.set_item("m19a_allows_chiral_slip", a.m19a_allows_chiral_slip)?;
    d.set_item("m19b_allows_chiral_slip", a.m19b_allows_chiral_slip)?;
    d.set_item("m19a_donoghue_slope", a.m19a_donoghue_slope)?;
    d.set_item("m19a_uv_tight_vs_naive_ratio", a.m19a_uv_tight_vs_naive_ratio)?;
    d.set_item("m19b_gw_g_over_c0_sq", a.m19b_gw_g_over_c0_sq)?;
    d.set_item("m19b_ppn_alpha1_bound", a.m19b_ppn_alpha1_bound)?;
    d.set_item("m19b_ppn_alpha2_bound", a.m19b_ppn_alpha2_bound)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_turner_model_18_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = turner_model_18::run_turner_model_18_audit();
    let d = PyDict::new(py);
    d.set_item("m18a_exp_form_factor_origin", a.m18a_exp_form_factor_origin)?;
    d.set_item("m18a_uv_cubic_peak_gamma1", a.m18a_uv_cubic_peak_gamma1)?;
    d.set_item("m18a_uv_cubic_bound_gamma1", a.m18a_uv_cubic_bound_gamma1)?;
    d.set_item("m18a_effective_weight_sample", a.m18a_effective_weight_sample)?;
    d.set_item("m18a_berry_gyro_work_dot", a.m18a_berry_gyro_work_dot)?;
    d.set_item("m18a_gpb_lt_mas_yr", a.m18a_gpb_lt_mas_yr)?;
    d.set_item("m18a_gpb_rel_err_vs_gr", a.m18a_gpb_rel_err_vs_gr)?;
    d.set_item("m18a_donoghue_slope", a.m18a_donoghue_slope)?;
    d.set_item("m18b_splitting_over_c0_sq", a.m18b_splitting_over_c0_sq)?;
    d.set_item("m18b_ppn_alpha1_bound", a.m18b_ppn_alpha1_bound)?;
    d.set_item("m18b_ppn_alpha2_bound", a.m18b_ppn_alpha2_bound)?;
    d.set_item("m18b_eta1_parity_zero", a.m18b_eta1_parity_zero)?;
    d.set_item("m18b_custodial_vortex_ratio", a.m18b_custodial_vortex_ratio)?;
    d.set_item("m18b_kahler_cushion_node", a.m18b_kahler_cushion_node)?;
    d.set_item("m18b_dual_schubert_torque_sum", a.m18b_dual_schubert_torque_sum)?;
    d.set_item("m18b_he4_kappa_m2_s", a.m18b_he4_kappa_m2_s)?;
    d.set_item("m18b_pr_lifetime_1au_yr", a.m18b_pr_lifetime_1au_yr)?;
    d.set_item("m18b_drori_kerr_rel_err", a.m18b_drori_kerr_rel_err)?;
    d.set_item("m18b_drori_mcguire_rel_err", a.m18b_drori_mcguire_rel_err)?;
    d.set_item("m18b_drori_te_lambda_boost", a.m18b_drori_te_lambda_boost)?;
    d.set_item("m18a_allows_plucker_vortex", a.m18a_allows_plucker_vortex)?;
    d.set_item("m18b_allows_plucker_vortex", a.m18b_allows_plucker_vortex)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_tangential_swirl_benchmark<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let b = tangential_swirl::run_tangential_swirl_benchmark();
    let d = PyDict::new(py);
    d.set_item("faraday_circulation_err", b.faraday_circulation_err)?;
    d.set_item("betatron_residual", b.betatron_residual)?;
    d.set_item("he4_kappa_m2_s", b.he4_kappa_m2_s)?;
    d.set_item("he4_kappa_rel_err_vs_vinen1961", b.he4_kappa_rel_err_vs_vinen1961)?;
    d.set_item("oam_jz_over_e_ratio_err", b.oam_jz_over_e_ratio_err)?;
    d.set_item("pr_lifetime_1au_beta1_yr", b.pr_lifetime_1au_beta1_yr)?;
    d.set_item("gpb_lt_predicted_mas_yr", b.gpb_lt_predicted_mas_yr)?;
    d.set_item("gpb_lt_rel_err_vs_everitt2011", b.gpb_lt_rel_err_vs_everitt2011)?;
    d.set_item("lt_work_dot_product", b.lt_work_dot_product)?;
    d.set_item("lt_double_radius_ratio", b.lt_double_radius_ratio)?;
    d.set_item("coriolis_f_45n_s_inv", b.coriolis_f_45n_s_inv)?;
    d.set_item("coriolis_work_dot_product", b.coriolis_work_dot_product)?;
    d.set_item("ss73_continuity_rel_err", b.ss73_continuity_rel_err)?;
    d.set_item("berry_gyro_work_dot_product", b.berry_gyro_work_dot_product)?;
    d.set_item("lamb_oseen_circ_ratio", b.lamb_oseen_circ_ratio)?;
    d.set_item("kahler_cushion_at_node", b.kahler_cushion_at_node)?;
    d.set_item("dual_schubert_torque_sum", b.dual_schubert_torque_sum)?;
    d.set_item("drori_kerr_three_photon_rel_err", b.drori_kerr_three_photon_rel_err)?;
    d.set_item("drori_mcguire_three_body_rel_err", b.drori_mcguire_three_body_rel_err)?;
    d.set_item("drori_te_lambda_boost_ratio", b.drori_te_lambda_boost_ratio)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_laser_holo_nanolith_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let a = grassmannian_circuit_sim::run_laser_holo_nanolith_audit();
    let d = PyDict::new(py);
    d.set_item("holo_recovered_sigma3_sq", a.holo_recovered_sigma3_sq)?;
    d.set_item("holo_recovered_zc_sq", a.holo_recovered_zc_sq)?;
    d.set_item("holo_crossed_axial_precision", a.holo_crossed_axial_precision)?;
    d.set_item("lhat_v1_raw_tb", a.lhat_v1_raw_tb)?;
    d.set_item("lhat_v1_usable_tb", a.lhat_v1_usable_tb)?;
    d.set_item("qft_rk_delta_t_c", a.qft_rk_delta_t_c)?;
    d.set_item("vacnt_reset_ps", a.vacnt_reset_ps)?;
    d.set_item("pressed_llm_lora_residual", a.pressed_llm_lora_residual)?;
    d.set_item(
        "pressed_llm_1t_models_per_cartridge",
        a.pressed_llm_1t_models_per_cartridge,
    )?;
    d.set_item("sted_linewidth_nm", a.sted_linewidth_nm)?;
    d.set_item("bragg_532_period_nm", a.bragg_532_period_nm)?;
    d.set_item("single_flash_sp3_hazards", a.single_flash_sp3_hazards)?;
    d.set_item("multi_flash_sp3_hazards", a.multi_flash_sp3_hazards)?;
    d.set_item("rad_recomb_1cycle_kj", a.rad_recomb_1cycle_kj)?;
    d.set_item("rad_recomb_10cycle_kj", a.rad_recomb_10cycle_kj)?;
    d.set_item("vortex_via_oam_out", a.vortex_via_oam_out)?;
    d.set_item("aqm_kelvin_v_sq", a.aqm_kelvin_v_sq)?;
    d.set_item("aqm_cbf_safe_power", a.aqm_cbf_safe_power)?;
    d.set_item("lcs_pet_shock_gpa", a.lcs_pet_shock_gpa)?;
    d.set_item("lcs_hydrocarbon_shock_gpa", a.lcs_hydrocarbon_shock_gpa)?;
    d.set_item("h2_plasma_sp2_sp3_selectivity", a.h2_plasma_sp2_sp3_selectivity)?;
    d.set_item("teal_carbon_net_cost_usd_kg", a.teal_carbon_net_cost_usd_kg)?;
    d.set_item("co2_scrub_net_cost_usd_kg", a.co2_scrub_net_cost_usd_kg)?;
    d.set_item("lcs_critical_strain_gap", a.lcs_critical_strain_gap)?;
    d.set_item("rgo_polycbd_f_enz", a.rgo_polycbd_f_enz)?;
    d.set_item("pcqd_purcell_lifetime_ns", a.pcqd_purcell_lifetime_ns)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_qtt_ndm_jeffrey_audit<'py>(py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
    let q = grassmannian_circuit_sim::run_qtt_ndm_jeffrey_audit();
    let d = PyDict::new(py);
    d.set_item("plucker_lindblad_comp_4_2", q.plucker_lindblad_comp_4_2)?;
    d.set_item("homodyne_meridian_z_drift", q.homodyne_meridian_z_drift)?;
    d.set_item("homodyne_equator_phi_kick", q.homodyne_equator_phi_kick)?;
    d.set_item("bell_concurrence_sq", q.bell_concurrence_sq)?;
    d.set_item("evanescent_v_osm", q.evanescent_v_osm)?;
    d.set_item("time_slit_fringe_thz", q.time_slit_fringe_thz)?;
    d.set_item("blockade_3ph_phase_rad", q.blockade_3ph_phase_rad)?;
    d.set_item("kerr_3ph_phase_rad", q.kerr_3ph_phase_rad)?;
    d.set_item("kahler_bohm_cushion", q.kahler_bohm_cushion)?;
    d.set_item("skyrmion_charge", q.skyrmion_charge)?;
    d.set_item("kitaev_topo_in_band", q.kitaev_topo_in_band)?;
    d.set_item("kitaev_topo_out_band", q.kitaev_topo_out_band)?;
    d.set_item("mzm_parity_contrast", q.mzm_parity_contrast)?;
    d.set_item("jeffrey_posterior", q.jeffrey_posterior)?;
    d.set_item("quantum_jeffrey_posterior", q.quantum_jeffrey_posterior)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
#[allow(clippy::too_many_arguments)]
fn py_mna_solve_spiking_rtd_sa_node<'py>(
    py: Python<'py>,
    v_supply: f64,
    r_series: f64,
    g_pos: f64,
    g_ndr: f64,
    g_load: f64,
    alpha_ns: f64,
    q0: f64,
    i_pulse: f64,
    i_sat: f64,
) -> PyResult<Bound<'py, PyDict>> {
    let (v_node2, g_rtd_eff, t_sa) = grassmannian_circuit_sim::mna_solve_spiking_rtd_sa_node(
        v_supply, r_series, g_pos, g_ndr, g_load, alpha_ns, q0, i_pulse, i_sat,
    )
    .map_err(pyo3::exceptions::PyValueError::new_err)?;
    let d = PyDict::new(py);
    d.set_item("v_node2", v_node2)?;
    d.set_item("g_rtd_eff", g_rtd_eff)?;
    d.set_item("t_sa", t_sa)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pyfunction]
fn py_integrated_3d_and_multidomain_simulators_audit<'py>(
    py: Python<'py>,
) -> PyResult<Bound<'py, PyDict>> {
    let s = grassmannian_circuit_sim::run_integrated_3d_and_multidomain_simulators_audit();
    let d = PyDict::new(py);
    d.set_item("thermo_mag_max_temp_k", s.thermo_mag_max_temp_k)?;
    d.set_item("thermo_mag_decomposed_count", s.thermo_mag_decomposed_count)?;
    d.set_item("fusion_3d_steps", s.fusion_3d_steps)?;
    d.set_item("fusion_3d_particles", s.fusion_3d_particles)?;
    d.set_item("wakefield_3d_particles", s.wakefield_3d_particles)?;
    d.set_item("wakefield_3d_omega_p", s.wakefield_3d_omega_p)?;
    d.set_item("fdtd_tr_to_forward_ratio", s.fdtd_tr_to_forward_ratio)?;
    d.set_item("fdtd_momentum_rel_err", s.fdtd_momentum_rel_err)?;
    d.set_item("mb_bloch_norm_max_err", s.mb_bloch_norm_max_err)?;
    d.set_item("mb_enz_rabi_boost", s.mb_enz_rabi_boost)?;
    d.set_item("ptc_k_gap_count", s.ptc_k_gap_count)?;
    d.set_item("ptc_thermal_margin_ns", s.ptc_thermal_margin_ns)?;
    d.set_item("lhat_v2_recovered_eff", s.lhat_v2_recovered_eff)?;
    d.set_item("bio_repressilator_klein_res", s.bio_repressilator_klein_res)?;
    d.set_item("bio_repressilator_stiefel_err", s.bio_repressilator_stiefel_err)?;
    Ok(d)
}

#[cfg(feature = "python")]
#[pymodule]
fn signals_numerical_adapter(m: &Bound<'_, PyModule>) -> PyResult<()> {
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_simulate_circuit_msb,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_expectation_pauli_hamiltonian_msb,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_sample_statevector_msb,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_mcweeny_purify_density_matrix,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_analyze_grassmann_qci_state,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_simulate_grassmann_plucker_hcb,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_simulate_noisy_density_msb,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        tequila_simulator::py_simulate_quantum_trajectories_mcwf_msb,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_verify_layer_group, m)?)?;
    m.add_function(wrap_pyfunction!(py_verify_all_80_layer_groups, m)?)?;
    m.add_function(wrap_pyfunction!(py_layer_group_orbit, m)?)?;
    m.add_function(wrap_pyfunction!(py_evaluate_gram_dpp, m)?)?;
    m.add_function(wrap_pyfunction!(py_nqueens_oracle_dpp_coverage, m)?)?;
    m.add_function(wrap_pyfunction!(py_solve_noci_generalized, m)?)?;
    m.add_function(wrap_pyfunction!(py_benchmark_stretched_h2_noci, m)?)?;
    m.add_function(wrap_pyfunction!(py_run_ebr_nqueens_benchmark, m)?)?;
    m.add_function(wrap_pyfunction!(py_extract_grid_objects, m)?)?;
    m.add_function(wrap_pyfunction!(py_apply_d4_grid_op_tequila, m)?)?;
    m.add_function(wrap_pyfunction!(py_synthesize_grid_program, m)?)?;
    m.add_function(wrap_pyfunction!(py_find_first_n_riemann_zeros, m)?)?;
    m.add_function(wrap_pyfunction!(py_compare_rs_c2_vs_c4, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_madelung_bohm_jensen_polya, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_gram_law_and_lehmer, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_regular_graphs_bass_ihara, m)?)?;
    m.add_function(wrap_pyfunction!(py_li_partial_coefficients, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_celestial_holography_and_turner_graviton,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_ba_lax_pair, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_akns_solitons, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_dual_schubert_qfim, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_sharoglazova_klaers_evanescent_qfim,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_carleman_euler_products, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_weil_gaussian_quad_form, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_segal_wilson_gr24_tau, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_riemann_spectral_bridge, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_carleman_det3_anomaly, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_weil_infinite_tail, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_finite_dim_fredholm_det, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_finite_rank_invariant_det, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_strip_gaussian_combo_decay, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_trace_class_lipschitz, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_connes_prolate_even_ground_pair,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_adelic_det3_counterterm, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_gln_li_and_prolate_lambda_tower,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_schubert_chart_transition_vortex,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_bateman_vs_chat_heff, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_clebsch_spinor_vorticity, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_taylor_green_2d, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_lamb_oseen_2d, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_beltrami_abc_3d, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_viscous_burgers_cole_hopf, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_compressible_nsk_korteweg_bd, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_riccati_grassmann_projection,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_bogoliubov_korteweg_stokes_and_rh,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_einstein_photoelectric, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_keldysh_strong_field, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_enz_oam_photoemission, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_soliton_two_pathway_photoemission,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_polariton_plasmon_photoemission,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_antimatter_alpha_g, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_celestial_ir_and_turner_model16,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_yang_mills_higgs_cpt, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_nuclear_fusion, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_extended_fusion_levers, m)?)?;
    m.add_function(wrap_pyfunction!(py_discover_and_score_fusion_loops, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_cascaded_recovery_loop, m)?)?;
    m.add_function(wrap_pyfunction!(py_evaluate_fusion_literature_check_figures, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_magnetics_and_metals, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_magnetics_dft_gddf_tem_qci_gxc, m)?)?;
    m.add_function(wrap_pyfunction!(py_simulate_reactor_cylinder_magnets_3d, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_magnetics_maxwell_twistor_photoelectric,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_simulate_welding_3d, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_coupled_thermo_magnetic_reactor,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_simulate_wakefield_reactor, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_nonthermal_pb11_efficiency, m)?)?;
    m.add_function(wrap_pyfunction!(py_run_wakefield_reactor_3d_sim, m)?)?;
    m.add_function(wrap_pyfunction!(py_run_fusion_reactor_3d_sim, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_quantum_trajectories_fusion_wakefield, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_triple_schubert_and_g_shp_osid, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_nonlinear_yoshida_g_shp_osid, m)?)?;
    m.add_function(wrap_pyfunction!(py_benchmark_3p1d_collapse_g_shp_osid, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_multipartite_entanglement_and_entropy_siphoning, m)?)?;
    m.add_function(wrap_pyfunction!(py_compute_pz_design_q_factors, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_frc_kp2_soliton_fusion, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_qci_one_shot_sysid, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qci_one_shot_sysid_literature_benchmarks,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qci_one_shot_sysid_sato_pdes,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_mlgru_qci_ncm_benchmarks, m)?)?;
    m.add_function(wrap_pyfunction!(py_mlgru_full_cell_step, m)?)?;
    m.add_function(wrap_pyfunction!(py_mlgru_qci_ncm_graphrag_and_kgc, m)?)?;
    m.add_function(wrap_pyfunction!(py_mlgru_rmsnorm_and_parallel_scan, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_mlgru_quantize_and_benchmark_alternatives,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_benchmark_mlgru_qci_ncm_arch, m)?)?;
    m.add_function(wrap_pyfunction!(py_mlgru_ternary_matmul_f64, m)?)?;
    m.add_function(wrap_pyfunction!(py_mlgru_packed_matvec_f32, m)?)?;
    m.add_function(wrap_pyfunction!(py_host_safetensors_mlgru, m)?)?;
    m.add_function(wrap_pyfunction!(py_host_gguf_mlgru, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_mlgru_ptq_base3_and_sparse, m)?)?;
    m.add_function(wrap_pyfunction!(py_plan_ngl_layer_split, m)?)?;
    m.add_function(wrap_pyfunction!(py_host_gguf_hybrid_ngl, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_quantum_gravity_sufficiency,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_qg_eng1_eng2, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_qg_eng3_eng4, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_qg_eng5, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng5_collapse_pde_and_operator_bmv,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_ingest_experimental_qg_datasets, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_qg_sections_10_to_13, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_sato_multipoint_nongaussian, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_inner_extremal_aretakis, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_horizonless_light_ring_echo, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_goroff_sagnotti_2coupling_rg, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_open_gates_3coupling_nonspherical_lab,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_model17a_ghost_free_uv_and_dirac,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_model17b_custodial_mechanisms,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_model17a_brst_unitarity_and_optical,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_model17b_superfluid_custodial_substrate,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_3p1d_nonlinear_collapse_backreaction,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_4d_wetterich_litim_frg, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_4d_os_reflection_and_continuum_limit,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_4d_euclidean_measure_ghp_minlos,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_4d_nongaussian_os_measure_u4,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_4d_continuum_quantum_dirac_hh,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng7_frg_ladder_os_nontriviality_and_stelle_vs_nonlocal,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng8_holonomy_flux_dense_dirac_brst,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng9_model17b_multiloop_ppn_nogo,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng10_sato_kpoint_otoc_untuned_qes,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng11_3p1d_bssn_aretakis_kerr_echo_qfim,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_qg_eng12_lab_telemetry_forecasts_and_qgc05,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_qg_eng13_promotion_protocol, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_superradiance_and_zeldovich, m)?)?;
    m.add_function(wrap_pyfunction!(py_solve_bec_step_horizon_smatrix, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_nv_superradiant_mean_field,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_simulate_superabsorption_reversal, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_superabsorption_dicke_nonlinear_reversal,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_grassmannian_maxwell_bloch_sit_and_enz,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_shg_opa_iodine_lhat_heatpump,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_audit_time_crystals, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_segal_2026_time_reflection_fdtd,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_circular_polarization_time_vs_space,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_simulate_ptc_floquet_k_gap, m)?)?;
    m.add_function(wrap_pyfunction!(py_simulate_ctc_and_dtc_cp1_dynamics, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_carbon_qc_tc, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_rgo_polycbd_ptc_and_rtg_dtc,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_simulate_lhat_v2_and_qci_ncm_mbr,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_audit_fresnel_kirchhoff_huygens_steiner,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_boffetta_osborne_zs_extract, m)?)?;
    m.add_class::<tequila_simulator::RustFastCircuit>()?;
    m.add_class::<tequila_simulator::RustFastHamiltonianSet>()?;
    m.add_class::<tautochrone_bus_bench::TautochroneAuditResult>()?;
    m.add_function(wrap_pyfunction!(
        tautochrone_bus_bench::py_benchmark_tautochrone_soliton_bus,
        m
    )?)?;
    m.add_class::<cannon_mask_cad::TautochroneWaistSpec>()?;
    m.add_function(wrap_pyfunction!(
        tautochrone_usdz_export::py_export_tautochrone_oam_usdz,
        m
    )?)?;
    bio::register_bio_submodule(m)?;
    m.add_class::<sato_grassmannian::Kp2Jet>()?;
    m.add_class::<sato_grassmannian::PlabicGr24Solver>()?;
    m.add_class::<sato_grassmannian::PlabicGrKNSolver>()?;
    m.add_class::<navier_stokes::IncompressibleSnapshot2D>()?;
    m.add_class::<navier_stokes::IncompressibleDualSchubertSolver2D>()?;
    m.add_class::<navier_stokes::CompressibleSnapshot1D>()?;
    m.add_class::<navier_stokes::CompressibleNskDualSchubertSolver1D>()?;
    m.add_function(wrap_pyfunction!(
        py_benchmark_sato_kp2_akns_navier_stokes_yoshida,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_benchmark_dissipative_symplectic_systems,
        m
    )?)?;
    m.add_class::<PyAtscFecPipeline>()?;
    m.add_class::<PyAtscTransmitterNode>()?;
    m.add_class::<PyAtscBistaticObservation>()?;
    m.add_class::<PyAtscOcclusionState>()?;
    m.add_function(wrap_pyfunction!(py_bench_atsc_gshp_vs_lms, m)?)?;
    m.add_function(wrap_pyfunction!(py_solve_atsc_occlusion_3d, m)?)?;
    m.add_function(wrap_pyfunction!(py_atsc_project_q4, m)?)?;
    m.add_function(wrap_pyfunction!(py_atsc_qci_causal_asymmetry, m)?)?;
    m.add_function(wrap_pyfunction!(py_atsc_alias_fold_2x, m)?)?;
    m.add_function(wrap_pyfunction!(py_atsc_single_stick_decode_cu8, m)?)?;
    m.add_function(wrap_pyfunction!(py_lhat_v3_v4_capacity_and_opa, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_photonic_spiking_soliton_bus_metrics,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_spiking_brain_ncm_energy_and_qfim_step,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_lhat_v5_classical_and_all_optical_lif,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(
        py_lhat_v3_v4_v5_critique_metrics,
        m
    )?)?;
    m.add_function(wrap_pyfunction!(py_mna_solve_divider_dc, m)?)?;
    m.add_function(wrap_pyfunction!(py_mna_rc_transient_be, m)?)?;
    m.add_function(wrap_pyfunction!(py_grassmannian_circuit_sim_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_optical_amplification_devices_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_plan_cnc_repeaters_and_bands, m)?)?;
    m.add_function(wrap_pyfunction!(py_laser_holo_nanolith_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_tangential_swirl_benchmark, m)?)?;
    m.add_function(wrap_pyfunction!(py_turner_model_18_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_stratton_chu_extensions_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_e_rel_zero_ladder, m)?)?;
    m.add_function(wrap_pyfunction!(py_oam_and_noisy_osid_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_soliton_bus_simulate, m)?)?;
    m.add_function(wrap_pyfunction!(py_soliton_telemetry_diagnostics, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_division_free_2x2, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_sweep_2x2_phase_diagram, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_sweep_1024_dpp_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_degenerate_continua_2x2, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_degenerate_continua_mxn, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_generalized_rps_warm_start, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_gebr_dpp_multi, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_ihara_bass_and_cocycles, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_gxc_homotopy_track, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_plabic_vrc_probe, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_zampetakis_n_sources, m)?)?;
    m.add_function(wrap_pyfunction!(py_nash_grover_qubit_estimate, m)?)?;
    m.add_function(wrap_pyfunction!(py_audit_nash_equilibrium, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_plucker_2x2, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_lord_shulman_bs, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_burgers_gamma_feedback, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_landau_mpemba_relax, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_qho_gpe_market, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_coupled_lord_shulman, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_ico_lord_shulman_nash, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_cole_hopf_burgers, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_qho_gpe_yoshida4, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_lord_shulman_bateman_spectral, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_akns_nls_soliton, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_uvm_bsb_butterfly, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_frey_stremme_check, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_lu_raz_mpemba, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_ahn2018_qho_mixture, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_benchmark_vs_bs, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_fit_dual_schubert_qho, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_gddf_vs_lord_shulman, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_gddf_tem_pde, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_g_shp_osid_recovery, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_uvm_bsb_butterfly_cn, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_american_put_uvm, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_uvm_2d_spread, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_qho_implied_smile, m)?)?;
    m.add_function(wrap_pyfunction!(py_std_nash_support_enum, m)?)?;
    m.add_function(wrap_pyfunction!(py_std_nash_lemke_howson, m)?)?;
    m.add_function(wrap_pyfunction!(py_std_nash_fictitious_play, m)?)?;
    m.add_function(wrap_pyfunction!(py_pareto_frontier_2d, m)?)?;
    m.add_function(wrap_pyfunction!(py_bimatrix_nash_pareto_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_ewl_quantum_pd_pareto, m)?)?;
    m.add_function(wrap_pyfunction!(py_zero_sum_primal_dual_lp, m)?)?;
    m.add_function(wrap_pyfunction!(py_yao_principle_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_grassmannian_quantum_minimax_2x2, m)?)?;
    m.add_function(wrap_pyfunction!(py_general_lp_solve, m)?)?;
    m.add_function(wrap_pyfunction!(py_robust_portfolio_minimax, m)?)?;
    m.add_function(wrap_pyfunction!(py_grassmannian_quantum_minimax_nxn, m)?)?;
    m.add_function(wrap_pyfunction!(py_slavnov_dpp_evaluate, m)?)?;
    m.add_function(wrap_pyfunction!(py_slavnov_dpp_greedy_select, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_mlgru_jeffrey_filter, m)?)?;
    m.add_function(wrap_pyfunction!(py_option_ncm_multiscale_surface, m)?)?;
    m.add_function(wrap_pyfunction!(py_causal_do_robust_portfolio, m)?)?;
    m.add_function(wrap_pyfunction!(py_phase_retrieval_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_cpml_3d_benchmark, m)?)?;
    m.add_function(wrap_pyfunction!(py_phase4_accuracy_perf_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_solve_spice_ac_netlist, m)?)?;
    m.add_function(wrap_pyfunction!(py_circuit_sim_phase23_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_solve_spice_dc_netlist, m)?)?;
    m.add_function(wrap_pyfunction!(py_stratton_chu_fdtd_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_turner_model_19_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_qtt_ndm_jeffrey_audit, m)?)?;
    m.add_function(wrap_pyfunction!(py_mna_solve_spiking_rtd_sa_node, m)?)?;
    m.add_function(wrap_pyfunction!(
        py_integrated_3d_and_multidomain_simulators_audit,
        m
    )?)?;
    Ok(())
}

#[cfg(feature = "cylinder")]
pub mod cylinder;

#[cfg(feature = "jhtdb")]
pub mod jhtdb;

/// A finite measured or simulated data origin.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum FlowDataOrigin {
    Measured,
    Simulated,
}

/// One time-indexed flow snapshot retained by the numerical adapter.
#[derive(Clone, Debug, PartialEq)]
pub struct FlowSnapshot {
    pub time: f64,
    pub pressure: f64,
    pub diagnostic: MadelungSample,
}

impl FlowSnapshot {
    pub fn validate(&self, tolerance: f64) -> Result<(), ValidationError> {
        require_finite("time", self.time)?;
        require_finite("pressure", self.pressure)?;
        self.diagnostic.validate(tolerance)
    }
}

/// Provenance metadata required before an artifact enters the numerical path.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct DatasetMetadata {
    pub artifact_reference: String,
    pub artifact_checksum: String,
    pub license_reference: String,
    pub unit_convention: String,
    pub calibration_reference: String,
    pub execution_context: String,
}

impl DatasetMetadata {
    pub fn validate(&self) -> Result<(), ValidationError> {
        let fields = [
            ("artifact_reference", &self.artifact_reference),
            ("artifact_checksum", &self.artifact_checksum),
            ("license_reference", &self.license_reference),
            ("unit_convention", &self.unit_convention),
            ("calibration_reference", &self.calibration_reference),
            ("execution_context", &self.execution_context),
        ];
        for (name, value) in fields {
            if value.trim().is_empty() {
                return Err(ValidationError::MissingMetadata(name));
            }
        }
        Ok(())
    }
}

/// A validated finite measured or simulated flow dataset.
#[derive(Clone, Debug, PartialEq)]
pub struct FlowDataset {
    pub origin: FlowDataOrigin,
    pub case_name: String,
    pub source_label: String,
    pub metadata: DatasetMetadata,
    pub snapshots: Vec<FlowSnapshot>,
    pub affine_velocity_rate: [f64; 3],
    pub ftle_window: f64,
}

impl FlowDataset {
    pub fn validate(&self, tolerance: f64) -> Result<(), ValidationError> {
        self.metadata.validate()?;
        if self.case_name.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("case_name"));
        }
        if self.source_label.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("source_label"));
        }
        if self.snapshots.is_empty() {
            return Err(ValidationError::EmptyDataset);
        }
        require_positive("ftle_window", self.ftle_window)?;
        for rate in self.affine_velocity_rate {
            require_finite("affine_velocity_rate", rate)?;
        }
        let mut previous_time = None;
        for snapshot in &self.snapshots {
            snapshot.validate(tolerance)?;
            if let Some(previous) = previous_time
                && snapshot.time <= previous
            {
                return Err(ValidationError::NonMonotonicTime);
            }
            previous_time = Some(snapshot.time);
        }
        Ok(())
    }

    pub fn affine_ftle(&self) -> Result<f64, ValidationError> {
        diagonal_affine_ftle(self.affine_velocity_rate, self.ftle_window)
    }
}

/// The relationship between source time coordinates and stored field rows.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum TimeAxisPolicy {
    Exact,
    PrefixByOne,
}

/// One spatial row from an external compressible-flow field dataset.
#[derive(Clone, Debug, PartialEq)]
pub struct FlowFieldSnapshot {
    pub time: f64,
    pub density: Vec<f64>,
    pub pressure: Vec<f64>,
    pub velocity_x: Vec<f64>,
}

impl FlowFieldSnapshot {
    fn validate(&self, spatial_count: usize) -> Result<(), ValidationError> {
        require_finite("field_time", self.time)?;
        if self.density.len() != spatial_count
            || self.pressure.len() != spatial_count
            || self.velocity_x.len() != spatial_count
        {
            return Err(ValidationError::ShapeMismatch("flow snapshot fields"));
        }
        for value in &self.density {
            require_finite("density", *value)?;
        }
        for value in &self.pressure {
            require_finite("pressure", *value)?;
        }
        for value in &self.velocity_x {
            require_finite("velocity_x", *value)?;
        }
        Ok(())
    }
}

/// A validated external measured or solver-produced field dataset.
#[derive(Clone, Debug, PartialEq)]
pub struct FlowFieldDataset {
    pub origin: FlowDataOrigin,
    pub case_name: String,
    pub source_label: String,
    pub metadata: DatasetMetadata,
    pub coordinates: Vec<f64>,
    pub time_coordinates: Vec<f64>,
    pub snapshots: Vec<FlowFieldSnapshot>,
    pub time_axis_policy: TimeAxisPolicy,
}

impl FlowFieldDataset {
    pub fn validate(&self, tolerance: f64) -> Result<(), ValidationError> {
        self.metadata.validate()?;
        if self.case_name.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("case_name"));
        }
        if self.source_label.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("source_label"));
        }
        require_nonnegative("coordinate_tolerance", tolerance)?;
        if self.coordinates.is_empty()
            || self.time_coordinates.is_empty()
            || self.snapshots.is_empty()
        {
            return Err(ValidationError::EmptyDataset);
        }

        let mut previous_coordinate = None;
        for coordinate in &self.coordinates {
            require_finite("coordinate", *coordinate)?;
            if let Some(previous) = previous_coordinate
                && *coordinate <= previous
            {
                return Err(ValidationError::NonMonotonicCoordinate("x-coordinate"));
            }
            previous_coordinate = Some(*coordinate);
        }

        match self.time_axis_policy {
            TimeAxisPolicy::Exact if self.time_coordinates.len() != self.snapshots.len() => {
                return Err(ValidationError::CoordinateLengthMismatch("time-coordinate"));
            }
            TimeAxisPolicy::PrefixByOne
                if self.time_coordinates.len() != self.snapshots.len() + 1 =>
            {
                return Err(ValidationError::CoordinateLengthMismatch("time-coordinate"));
            }
            _ => {}
        }

        let mut previous_time = None;
        for (index, time) in self.time_coordinates.iter().enumerate() {
            require_finite("time-coordinate", *time)?;
            if let Some(previous) = previous_time
                && *time <= previous
            {
                return Err(ValidationError::NonMonotonicTime);
            }
            previous_time = Some(*time);
            if index < self.snapshots.len()
                && (self.snapshots[index].time - *time).abs() > tolerance
            {
                return Err(ValidationError::CoordinateMismatch("snapshot time"));
            }
        }

        let mut previous_snapshot_time = None;
        for snapshot in &self.snapshots {
            snapshot.validate(self.coordinates.len())?;
            if let Some(previous) = previous_snapshot_time
                && snapshot.time <= previous
            {
                return Err(ValidationError::NonMonotonicTime);
            }
            previous_snapshot_time = Some(snapshot.time);
        }
        Ok(())
    }

    pub fn spatial_count(&self) -> usize {
        self.coordinates.len()
    }

    pub fn snapshot_count(&self) -> usize {
        self.snapshots.len()
    }

    pub fn max_abs_velocity_x(&self) -> f64 {
        self.snapshots
            .iter()
            .flat_map(|snapshot| snapshot.velocity_x.iter())
            .map(|value| value.abs())
            .fold(0.0, f64::max)
    }
}

/// A vector field frame with optional pressure, velocity gradients, and mask.
#[derive(Clone, Debug, PartialEq)]
pub struct VectorFieldFrame {
    pub time: f64,
    pub velocity: Vec<[f64; 3]>,
    pub pressure: Option<Vec<f64>>,
    pub velocity_gradient: Option<Vec<[[f64; 3]; 3]>>,
    pub valid_mask: Option<Vec<bool>>,
}

/// A common summary boundary for measured or solver-produced vector fields.
#[derive(Clone, Debug, PartialEq)]
pub struct VectorFieldDataset {
    pub origin: FlowDataOrigin,
    pub case_name: String,
    pub source_label: String,
    pub metadata: DatasetMetadata,
    pub points: Vec<[f64; 3]>,
    pub times: Vec<f64>,
    pub frames: Vec<VectorFieldFrame>,
    pub spatial_interpolation: String,
    pub temporal_interpolation: String,
}

impl VectorFieldDataset {
    pub fn validate(&self, tolerance: f64) -> Result<(), ValidationError> {
        self.metadata.validate()?;
        if self.case_name.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("case_name"));
        }
        if self.source_label.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("source_label"));
        }
        if self.spatial_interpolation.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("spatial_interpolation"));
        }
        if self.temporal_interpolation.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("temporal_interpolation"));
        }
        require_nonnegative("vector_field_tolerance", tolerance)?;
        if self.points.is_empty() || self.times.is_empty() || self.frames.is_empty() {
            return Err(ValidationError::EmptyDataset);
        }
        if self.times.len() != self.frames.len() {
            return Err(ValidationError::ShapeMismatch(
                "vector field time/frame count",
            ));
        }
        for point in &self.points {
            for coordinate in point {
                require_finite("point_coordinate", *coordinate)?;
            }
        }
        let mut previous_time = None;
        for (index, time) in self.times.iter().enumerate() {
            require_finite("vector_field_time", *time)?;
            if let Some(previous) = previous_time
                && *time <= previous
            {
                return Err(ValidationError::NonMonotonicTime);
            }
            previous_time = Some(*time);
            if (self.frames[index].time - *time).abs() > tolerance {
                return Err(ValidationError::CoordinateMismatch("vector frame time"));
            }
            self.frames[index].validate(self.points.len())?;
        }
        Ok(())
    }
}

impl VectorFieldFrame {
    fn validate(&self, point_count: usize) -> Result<(), ValidationError> {
        require_finite("vector_field_frame_time", self.time)?;
        if self.velocity.len() != point_count {
            return Err(ValidationError::ShapeMismatch("velocity point count"));
        }
        if let Some(pressure) = &self.pressure
            && pressure.len() != point_count
        {
            return Err(ValidationError::ShapeMismatch("pressure point count"));
        }
        if let Some(gradient) = &self.velocity_gradient
            && gradient.len() != point_count
        {
            return Err(ValidationError::ShapeMismatch("gradient point count"));
        }
        if let Some(mask) = &self.valid_mask
            && mask.len() != point_count
        {
            return Err(ValidationError::ShapeMismatch("velocity mask point count"));
        }
        for index in 0..point_count {
            let valid = self.valid_mask.as_ref().is_none_or(|mask| mask[index]);
            if valid {
                for component in self.velocity[index] {
                    require_finite("velocity_component", component)?;
                }
                if let Some(pressure) = &self.pressure {
                    require_finite("pressure", pressure[index])?;
                }
                if let Some(gradient) = &self.velocity_gradient {
                    for row in gradient[index] {
                        for component in row {
                            require_finite("velocity_gradient", component)?;
                        }
                    }
                }
            }
        }
        Ok(())
    }
}

/// Status of a numerical diagnostic handoff.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum DiagnosticStatus {
    Computed,
    Incomplete,
    Invalid,
}

/// A finite-time FTLE result with its numerical provenance and error budget.
#[derive(Clone, Debug, PartialEq)]
pub struct FtleResult {
    pub status: DiagnosticStatus,
    pub values: Vec<f64>,
    pub time_window: f64,
    pub seed_spacing: f64,
    pub spatial_interpolation: String,
    pub temporal_interpolation: String,
    pub trajectory_integrator: String,
    pub deformation_method: String,
    pub integration_error: f64,
    pub interpolation_error: f64,
    pub convergence_delta: Option<f64>,
}

impl FtleResult {
    pub fn validate(&self) -> Result<(), ValidationError> {
        require_positive("ftle_time_window", self.time_window.abs())?;
        require_positive("ftle_seed_spacing", self.seed_spacing)?;
        require_nonnegative("ftle_integration_error", self.integration_error)?;
        require_nonnegative("ftle_interpolation_error", self.interpolation_error)?;
        if self.spatial_interpolation.trim().is_empty() {
            return Err(ValidationError::MissingMetadata(
                "ftle_spatial_interpolation",
            ));
        }
        if self.temporal_interpolation.trim().is_empty() {
            return Err(ValidationError::MissingMetadata(
                "ftle_temporal_interpolation",
            ));
        }
        if self.trajectory_integrator.trim().is_empty() {
            return Err(ValidationError::MissingMetadata(
                "ftle_trajectory_integrator",
            ));
        }
        if self.deformation_method.trim().is_empty() {
            return Err(ValidationError::MissingMetadata("ftle_deformation_method"));
        }
        if let Some(delta) = self.convergence_delta {
            require_nonnegative("ftle_convergence_delta", delta)?;
        }
        for value in &self.values {
            require_finite("ftle_value", *value)?;
        }
        if self.status == DiagnosticStatus::Computed && self.values.is_empty() {
            return Err(ValidationError::EmptyGrid);
        }
        Ok(())
    }

    pub fn is_converged(&self, tolerance: f64) -> Result<bool, ValidationError> {
        require_nonnegative("ftle_convergence_tolerance", tolerance)?;
        self.validate()?;
        Ok(self
            .convergence_delta
            .is_some_and(|delta| delta <= tolerance))
    }
}

#[cfg(feature = "hdf5")]
pub mod hdf5_io {
    use super::*;
    use hdf5_pure::File;
    use sha2::{Digest, Sha256};
    use std::path::Path;

    const PDEBENCH_SOD6_SHA256: &str =
        "43fe3a129579cd8bd38d5a84502a9f45ed307d8af55fdc631d8fba53998e4d74";

    /// Errors raised while opening or validating an external HDF5 artifact.
    #[derive(Clone, Debug, PartialEq)]
    pub enum Hdf5IngestionError {
        Read(String),
        Validation(ValidationError),
    }

    impl fmt::Display for Hdf5IngestionError {
        fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
            write!(formatter, "{self:?}")
        }
    }

    impl std::error::Error for Hdf5IngestionError {}

    impl From<ValidationError> for Hdf5IngestionError {
        fn from(error: ValidationError) -> Self {
            Self::Validation(error)
        }
    }

    /// Metadata for the public PDEBench/DaRUS Sod6 artifact.
    pub fn pdebench_sod6_metadata() -> DatasetMetadata {
        DatasetMetadata {
            artifact_reference:
                "https://darus.uni-stuttgart.de/api/access/datafile/133150".into(),
            artifact_checksum: "sha256:43fe3a129579cd8bd38d5a84502a9f45ed307d8af55fdc631d8fba53998e4d74;md5:adb2d95bf0d48e03bc0d8f4a2cbcd1c6".into(),
            license_reference: "https://creativecommons.org/licenses/by/4.0/".into(),
            unit_convention:
                "PDEBench dimensionless CFD variables; x/t coordinates as stored".into(),
            calibration_reference: "solver-produced; no experimental calibration".into(),
            execution_context:
                "PDEBench Sod6; HDF5; density/pressure/Vx; prefix 201 of 202 t-coordinate values"
                    .into(),
        }
    }

    /// Read the compact PDEBench Sod6 shock-tube artifact.
    pub fn read_pdebench_sod6<P: AsRef<Path>>(
        path: P,
    ) -> Result<FlowFieldDataset, Hdf5IngestionError> {
        let file = File::open(path).map_err(|error| Hdf5IngestionError::Read(error.to_string()))?;
        let actual_checksum = format!("{:x}", Sha256::digest(file.as_bytes()));
        if actual_checksum != PDEBENCH_SOD6_SHA256 {
            return Err(Hdf5IngestionError::Read(format!(
                "PDEBench Sod6 SHA-256 mismatch: expected {PDEBENCH_SOD6_SHA256}, got {actual_checksum}"
            )));
        }
        let (density_shape, density) = read_f64_dataset(&file, "density")?;
        let (pressure_shape, pressure) = read_f64_dataset(&file, "pressure")?;
        let (velocity_shape, velocity_x) = read_f64_dataset(&file, "Vx")?;
        let (coordinate_shape, coordinates) = read_f64_dataset(&file, "x-coordinate")?;
        let (time_shape, time_coordinates) = read_f64_dataset(&file, "t-coordinate")?;

        if density_shape.len() != 2
            || pressure_shape != density_shape
            || velocity_shape != density_shape
        {
            return Err(ValidationError::ShapeMismatch("PDEBench field arrays").into());
        }
        if coordinate_shape.len() != 1 || coordinate_shape[0] != density_shape[1] {
            return Err(ValidationError::ShapeMismatch("PDEBench x-coordinate").into());
        }
        if time_shape.len() != 1 {
            return Err(ValidationError::ShapeMismatch("PDEBench t-coordinate").into());
        }

        let snapshot_count = checked_dimension(density_shape[0], "snapshot")?;
        let spatial_count = checked_dimension(density_shape[1], "spatial")?;
        let expected_values = snapshot_count.checked_mul(spatial_count).ok_or_else(|| {
            Hdf5IngestionError::Read("PDEBench field shape overflows usize".into())
        })?;
        if density.len() != expected_values
            || pressure.len() != expected_values
            || velocity_x.len() != expected_values
        {
            return Err(ValidationError::ShapeMismatch("PDEBench field values").into());
        }

        let time_axis_policy = if time_coordinates.len() == snapshot_count {
            TimeAxisPolicy::Exact
        } else if time_coordinates.len() == snapshot_count + 1 {
            TimeAxisPolicy::PrefixByOne
        } else {
            return Err(ValidationError::CoordinateLengthMismatch("PDEBench t-coordinate").into());
        };

        let snapshots = (0..snapshot_count)
            .map(|row| {
                let start = row * spatial_count;
                let end = start + spatial_count;
                FlowFieldSnapshot {
                    time: time_coordinates[row],
                    density: density[start..end].to_vec(),
                    pressure: pressure[start..end].to_vec(),
                    velocity_x: velocity_x[start..end].to_vec(),
                }
            })
            .collect();
        let dataset = FlowFieldDataset {
            origin: FlowDataOrigin::Simulated,
            case_name: "PDEBench 1D CFD Sod6 shock tube".into(),
            source_label: "PDEBench / DaRUS / Sod6.hdf5".into(),
            metadata: pdebench_sod6_metadata(),
            coordinates,
            time_coordinates,
            snapshots,
            time_axis_policy,
        };
        dataset.validate(1e-12)?;
        Ok(dataset)
    }

    fn read_f64_dataset(
        file: &File,
        name: &'static str,
    ) -> Result<(Vec<u64>, Vec<f64>), Hdf5IngestionError> {
        let dataset = file
            .dataset(name)
            .map_err(|error| Hdf5IngestionError::Read(format!("{name}: {error}")))?;
        let shape = dataset
            .shape()
            .map_err(|error| Hdf5IngestionError::Read(format!("{name} shape: {error}")))?;
        let values = dataset
            .read_f64()
            .map_err(|error| Hdf5IngestionError::Read(format!("{name} values: {error}")))?;
        Ok((shape, values))
    }

    fn checked_dimension(value: u64, name: &'static str) -> Result<usize, Hdf5IngestionError> {
        usize::try_from(value)
            .map_err(|_| Hdf5IngestionError::Read(format!("{name} dimension exceeds usize")))
    }
}

/// A deterministic simulated fixture for adapter and Lean-handoff tests.
pub fn simulated_affine_fixture() -> FlowDataset {
    let metadata = DatasetMetadata {
        artifact_reference: "synthetic://signals/affine-flow-v1".into(),
        artifact_checksum: "sha256:signals-affine-flow-v1".into(),
        license_reference: "internal synthetic fixture".into(),
        unit_convention: "SI".into(),
        calibration_reference: "analytic-fixture-v1".into(),
        execution_context: "affine-flow; analytic-flow-map; no-solver".into(),
    };
    let covariance = [[1.0, 0.1, 0.0], [0.1, 2.0, 0.0], [0.0, 0.0, 0.5]];
    let diagnostic = |time: f64| MadelungSample {
        mass_density: 2.0,
        mean_velocity: [0.2 * time, 0.1 * time, 0.0],
        covariance,
        compressibility: 0.5,
        healing_length: 0.1,
        spatial_step: 0.01,
        time_step: 0.001,
        ftle_window: 1.0,
        ftle_indicator: 0.2,
    };
    FlowDataset {
        origin: FlowDataOrigin::Simulated,
        case_name: "affine flow validation case".into(),
        source_label: "analytic simulated fixture".into(),
        metadata,
        snapshots: vec![
            FlowSnapshot {
                time: 0.0,
                pressure: 101_325.0,
                diagnostic: diagnostic(0.0),
            },
            FlowSnapshot {
                time: 1.0,
                pressure: 101_325.0,
                diagnostic: diagnostic(1.0),
            },
        ],
        affine_velocity_rate: [0.2, 0.1, 0.0],
        ftle_window: 1.0,
    }
}

/// A finite weak trace and flux-jump result.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WeakTraceJump {
    pub left_trace: f64,
    pub right_trace: f64,
    pub prescribed_trace_jump: f64,
    pub trace_jump_tolerance: f64,
    pub left_flux: f64,
    pub right_flux: f64,
    pub prescribed_flux_jump: f64,
    pub flux_jump_tolerance: f64,
    pub weak_derivative_pairing: f64,
    pub test_function_boundary_term: f64,
    pub weak_balance_tolerance: f64,
}

impl WeakTraceJump {
    pub fn trace_jump(&self) -> f64 {
        self.right_trace - self.left_trace
    }

    pub fn flux_jump(&self) -> f64 {
        self.right_flux - self.left_flux
    }

    pub fn trace_jump_residual(&self) -> f64 {
        self.trace_jump() - self.prescribed_trace_jump
    }

    pub fn flux_jump_residual(&self) -> f64 {
        self.flux_jump() - self.prescribed_flux_jump
    }

    pub fn trace_jump_consistent(&self) -> bool {
        self.trace_jump_residual().abs() <= self.trace_jump_tolerance
    }

    pub fn flux_jump_consistent(&self) -> bool {
        self.flux_jump_residual().abs() <= self.flux_jump_tolerance
    }

    pub fn weak_balance_residual(&self) -> f64 {
        self.weak_derivative_pairing - self.test_function_boundary_term - self.flux_jump()
    }

    pub fn validate(&self) -> Result<(), ValidationError> {
        for (name, value) in [
            ("left_trace", self.left_trace),
            ("right_trace", self.right_trace),
            ("prescribed_trace_jump", self.prescribed_trace_jump),
            ("trace_jump_tolerance", self.trace_jump_tolerance),
            ("left_flux", self.left_flux),
            ("right_flux", self.right_flux),
            ("prescribed_flux_jump", self.prescribed_flux_jump),
            ("flux_jump_tolerance", self.flux_jump_tolerance),
            ("weak_derivative_pairing", self.weak_derivative_pairing),
            (
                "test_function_boundary_term",
                self.test_function_boundary_term,
            ),
            ("weak_balance_tolerance", self.weak_balance_tolerance),
        ] {
            require_finite(name, value)?;
        }
        require_nonnegative("weak_balance_tolerance", self.weak_balance_tolerance)?;
        require_nonnegative("trace_jump_tolerance", self.trace_jump_tolerance)?;
        require_nonnegative("flux_jump_tolerance", self.flux_jump_tolerance)?;
        Ok(())
    }
}

/// A finite Madelung/GP diagnostic sample.
#[derive(Clone, Debug, PartialEq)]
pub struct MadelungSample {
    pub mass_density: f64,
    pub mean_velocity: [f64; 3],
    pub covariance: [[f64; 3]; 3],
    pub compressibility: f64,
    pub healing_length: f64,
    pub spatial_step: f64,
    pub time_step: f64,
    pub ftle_window: f64,
    pub ftle_indicator: f64,
}

impl MadelungSample {
    pub fn validate(&self, tolerance: f64) -> Result<(), ValidationError> {
        require_positive("mass_density", self.mass_density)?;
        require_nonnegative("compressibility", self.compressibility)?;
        require_positive("healing_length", self.healing_length)?;
        require_positive("spatial_step", self.spatial_step)?;
        require_positive("time_step", self.time_step)?;
        require_positive("ftle_window", self.ftle_window)?;
        require_finite("ftle_indicator", self.ftle_indicator)?;
        for value in self.mean_velocity {
            require_finite("mean_velocity", value)?;
        }
        for row in self.covariance {
            for value in row {
                require_finite("covariance", value)?;
            }
        }
        if !covariance_is_symmetric(&self.covariance, tolerance) {
            return Err(ValidationError::CovarianceNotSymmetric);
        }
        if !covariance_is_positive_semidefinite(&self.covariance, tolerance) {
            return Err(ValidationError::CovarianceNotPositiveSemidefinite);
        }
        Ok(())
    }
}

/// A finite indexed diagnostic grid.
#[derive(Clone, Debug, PartialEq)]
pub struct MadelungGrid {
    pub samples: Vec<MadelungSample>,
}

impl MadelungGrid {
    pub fn validate(&self, tolerance: f64) -> Result<(), ValidationError> {
        if self.samples.is_empty() {
            return Err(ValidationError::EmptyGrid);
        }
        for sample in &self.samples {
            sample.validate(tolerance)?;
        }
        Ok(())
    }
}

/// Compute FTLE from the largest singular value of a finite flow-map derivative.
pub fn ftle_from_singular_values(
    singular_values: [f64; 3],
    window: f64,
) -> Result<f64, ValidationError> {
    require_positive("ftle_window", window.abs())?;
    for value in singular_values {
        require_positive("singular_value", value)?;
    }
    let largest = singular_values
        .into_iter()
        .fold(f64::NEG_INFINITY, f64::max);
    Ok(largest.ln() / window.abs())
}

/// Exact FTLE magnitude for a diagonal affine flow-map rate over a positive window.
pub fn diagonal_affine_ftle(rates: [f64; 3], window: f64) -> Result<f64, ValidationError> {
    require_positive("ftle_window", window)?;
    let singular_values = rates.map(|rate| (rate * window).exp());
    ftle_from_singular_values(singular_values, window)
}

/// A compact deterministic self-check used by the native CLI.
pub fn self_check() -> Result<(), ValidationError> {
    let dataset = simulated_affine_fixture();
    dataset.validate(1e-12)?;
    if (dataset.affine_ftle()? - 0.2).abs() > 1e-12 {
        return Err(ValidationError::ResidualTooLarge("simulated affine FTLE"));
    }

    let metadata = DatasetMetadata {
        artifact_reference: "synthetic://uniform-flow".into(),
        artifact_checksum: "sha256:synthetic".into(),
        license_reference: "internal".into(),
        unit_convention: "SI".into(),
        calibration_reference: "fixture-v1".into(),
        execution_context: "analytic-affine-flow".into(),
    };
    metadata.validate()?;

    let jump = WeakTraceJump {
        left_trace: 1.0,
        right_trace: 3.0,
        prescribed_trace_jump: 2.0,
        trace_jump_tolerance: 1e-9,
        left_flux: 4.0,
        right_flux: 5.0,
        prescribed_flux_jump: 1.0,
        flux_jump_tolerance: 1e-9,
        weak_derivative_pairing: 7.0,
        test_function_boundary_term: 6.0,
        weak_balance_tolerance: 1e-9,
    };
    jump.validate()?;
    if jump.trace_jump_residual().abs() > 1e-9
        || jump.flux_jump_residual().abs() > 1e-9
        || jump.weak_balance_residual().abs() > 1e-9
        || !jump.trace_jump_consistent()
        || !jump.flux_jump_consistent()
    {
        return Err(ValidationError::ResidualTooLarge("weak trace"));
    }

    let covariance = [[1.0, 0.1, 0.0], [0.1, 2.0, 0.0], [0.0, 0.0, 0.5]];
    let sample = MadelungSample {
        mass_density: 2.0,
        mean_velocity: [0.0, 0.0, 0.0],
        covariance,
        compressibility: 0.5,
        healing_length: 0.1,
        spatial_step: 0.01,
        time_step: 0.001,
        ftle_window: 1.0,
        ftle_indicator: diagonal_affine_ftle([0.2, 0.1, 0.0], 1.0)?,
    };
    sample.validate(1e-12)?;
    let grid = MadelungGrid {
        samples: vec![sample],
    };
    grid.validate(1e-12)?;
    Ok(())
}

/// Validation failures at the numerical boundary.
#[derive(Clone, Debug, PartialEq)]
pub enum ValidationError {
    MissingMetadata(&'static str),
    NonFinite(&'static str),
    NonPositive(&'static str),
    Negative(&'static str),
    EmptyGrid,
    EmptyDataset,
    NonMonotonicTime,
    NonMonotonicCoordinate(&'static str),
    CoordinateLengthMismatch(&'static str),
    CoordinateMismatch(&'static str),
    ShapeMismatch(&'static str),
    CovarianceNotSymmetric,
    CovarianceNotPositiveSemidefinite,
    ResidualTooLarge(&'static str),
}

impl fmt::Display for ValidationError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{self:?}")
    }
}

impl std::error::Error for ValidationError {}

pub(crate) fn require_finite(name: &'static str, value: f64) -> Result<(), ValidationError> {
    if value.is_finite() {
        Ok(())
    } else {
        Err(ValidationError::NonFinite(name))
    }
}

pub(crate) fn require_positive(name: &'static str, value: f64) -> Result<(), ValidationError> {
    require_finite(name, value)?;
    if value > 0.0 {
        Ok(())
    } else {
        Err(ValidationError::NonPositive(name))
    }
}

pub(crate) fn require_nonnegative(name: &'static str, value: f64) -> Result<(), ValidationError> {
    require_finite(name, value)?;
    if value >= 0.0 {
        Ok(())
    } else {
        Err(ValidationError::Negative(name))
    }
}

fn covariance_is_symmetric(covariance: &[[f64; 3]; 3], tolerance: f64) -> bool {
    (0..3).all(|row| {
        (0..3).all(|column| (covariance[row][column] - covariance[column][row]).abs() <= tolerance)
    })
}

fn covariance_is_positive_semidefinite(covariance: &[[f64; 3]; 3], tolerance: f64) -> bool {
    let a = covariance;
    let minor_0 = a[0][0];
    let minor_1 = a[1][1];
    let minor_2 = a[2][2];
    let minor_01 = a[0][0] * a[1][1] - a[0][1] * a[1][0];
    let minor_02 = a[0][0] * a[2][2] - a[0][2] * a[2][0];
    let minor_12 = a[1][1] * a[2][2] - a[1][2] * a[2][1];
    let determinant = a[0][0] * (a[1][1] * a[2][2] - a[1][2] * a[2][1])
        - a[0][1] * (a[1][0] * a[2][2] - a[1][2] * a[2][0])
        + a[0][2] * (a[1][0] * a[2][1] - a[1][1] * a[2][0]);
    [
        minor_0,
        minor_1,
        minor_2,
        minor_01,
        minor_02,
        minor_12,
        determinant,
    ]
    .into_iter()
    .all(|minor| minor >= -tolerance)
}

#[cfg(feature = "vortex")]
pub mod vortex_io {
    use vortex::VortexSessionDefault;
    use vortex::array::arrays::PrimitiveArray;
    use vortex::array::validity::Validity;
    use vortex::array::{IntoArray, stream::ArrayStreamExt};
    use vortex::buffer::{ByteBufferMut, buffer};
    use vortex::file::{OpenOptionsSessionExt, WriteOptionsSessionExt};
    use vortex::session::VortexSession;

    /// Write and read a fixed scalar fixture through Vortex in memory.
    pub async fn round_trip_fixed_u64() -> Result<usize, String> {
        let session = VortexSession::default();
        let array = PrimitiveArray::new(buffer![0u64, 1, 2, 3, 4], Validity::NonNullable);
        let mut bytes = ByteBufferMut::empty();
        session
            .write_options()
            .write(&mut bytes, array.into_array().to_array_stream())
            .await
            .map_err(|error| error.to_string())?;
        let file = session
            .open_options()
            .open_buffer(bytes)
            .map_err(|error| error.to_string())?;
        let decoded = file
            .scan()
            .map_err(|error| error.to_string())?
            .into_array_stream()
            .map_err(|error| error.to_string())?
            .read_all()
            .await
            .map_err(|error| error.to_string())?;
        Ok(decoded.len())
    }

    #[cfg(test)]
    mod tests {
        #[tokio::test]
        async fn fixed_fixture_round_trips() {
            assert_eq!(super::round_trip_fixed_u64().await.unwrap(), 5);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn metadata_rejects_missing_fields() {
        let metadata = DatasetMetadata {
            artifact_reference: String::new(),
            artifact_checksum: "sha256:test".into(),
            license_reference: "fixture".into(),
            unit_convention: "SI".into(),
            calibration_reference: "cal-v1".into(),
            execution_context: "analytic".into(),
        };
        assert_eq!(
            metadata.validate(),
            Err(ValidationError::MissingMetadata("artifact_reference"))
        );
    }

    #[test]
    fn simulated_fixture_validates_and_produces_ftle() {
        let dataset = simulated_affine_fixture();
        assert_eq!(dataset.origin, FlowDataOrigin::Simulated);
        dataset.validate(1e-12).unwrap();
        assert!((dataset.affine_ftle().unwrap() - 0.2).abs() < 1e-12);
        assert_eq!(dataset.snapshots.len(), 2);
    }

    #[test]
    fn dataset_rejects_non_monotonic_time() {
        let mut dataset = simulated_affine_fixture();
        dataset.snapshots[1].time = 0.0;
        assert_eq!(
            dataset.validate(1e-12),
            Err(ValidationError::NonMonotonicTime)
        );
    }

    #[test]
    fn weak_jump_and_balance_are_recovered() {
        let jump = WeakTraceJump {
            left_trace: 1.0,
            right_trace: 3.0,
            prescribed_trace_jump: 2.0,
            trace_jump_tolerance: 1e-12,
            left_flux: 4.0,
            right_flux: 5.0,
            prescribed_flux_jump: 1.0,
            flux_jump_tolerance: 1e-12,
            weak_derivative_pairing: 7.0,
            test_function_boundary_term: 6.0,
            weak_balance_tolerance: 1e-12,
        };
        jump.validate().unwrap();
        assert_eq!(jump.trace_jump(), 2.0);
        assert_eq!(jump.flux_jump(), 1.0);
        assert_eq!(jump.weak_balance_residual(), 0.0);
    }

    #[test]
    fn covariance_and_affine_ftle_are_validated() {
        let sample = MadelungSample {
            mass_density: 1.0,
            mean_velocity: [0.0; 3],
            covariance: [[1.0, 0.0, 0.0], [0.0, 2.0, 0.0], [0.0, 0.0, 3.0]],
            compressibility: 0.25,
            healing_length: 0.5,
            spatial_step: 0.01,
            time_step: 0.001,
            ftle_window: 1.0,
            ftle_indicator: diagonal_affine_ftle([0.25, 0.1, 0.0], 1.0).unwrap(),
        };
        sample.validate(1e-12).unwrap();
        assert!((sample.ftle_indicator - 0.25).abs() < 1e-12);
    }

    #[test]
    fn non_psd_covariance_is_rejected() {
        let sample = MadelungSample {
            mass_density: 1.0,
            mean_velocity: [0.0; 3],
            covariance: [[1.0, 2.0, 0.0], [2.0, 1.0, 0.0], [0.0, 0.0, 1.0]],
            compressibility: 0.25,
            healing_length: 0.5,
            spatial_step: 0.01,
            time_step: 0.001,
            ftle_window: 1.0,
            ftle_indicator: 0.0,
        };
        assert_eq!(
            sample.validate(1e-12),
            Err(ValidationError::CovarianceNotPositiveSemidefinite)
        );
    }

    #[test]
    fn vector_field_and_ftle_metadata_are_validated() {
        let metadata = DatasetMetadata {
            artifact_reference: "synthetic://vector-field".into(),
            artifact_checksum: "sha256:test".into(),
            license_reference: "internal".into(),
            unit_convention: "SI".into(),
            calibration_reference: "test".into(),
            execution_context: "finite-grid".into(),
        };
        let dataset = VectorFieldDataset {
            origin: FlowDataOrigin::Simulated,
            case_name: "vector control".into(),
            source_label: "unit fixture".into(),
            metadata,
            points: vec![[0.0, 0.0, 0.0], [1.0, 0.0, 0.0]],
            times: vec![0.0, 0.1],
            frames: vec![
                VectorFieldFrame {
                    time: 0.0,
                    velocity: vec![[1.0, 0.0, 0.0], [1.0, 0.0, 0.0]],
                    pressure: Some(vec![1.0, 1.0]),
                    velocity_gradient: None,
                    valid_mask: Some(vec![true, true]),
                },
                VectorFieldFrame {
                    time: 0.1,
                    velocity: vec![[1.0, 0.0, 0.0], [1.0, 0.0, 0.0]],
                    pressure: Some(vec![1.0, 1.0]),
                    velocity_gradient: None,
                    valid_mask: Some(vec![true, true]),
                },
            ],
            spatial_interpolation: "linear".into(),
            temporal_interpolation: "none".into(),
        };
        dataset.validate(1e-12).unwrap();

        let result = FtleResult {
            status: DiagnosticStatus::Computed,
            values: vec![0.0, 0.1],
            time_window: 0.1,
            seed_spacing: 1.0,
            spatial_interpolation: "linear".into(),
            temporal_interpolation: "none".into(),
            trajectory_integrator: "RK2".into(),
            deformation_method: "centered finite difference".into(),
            integration_error: 1e-6,
            interpolation_error: 2e-6,
            convergence_delta: Some(3e-6),
        };
        assert!(result.is_converged(1e-5).unwrap());
        result.validate().unwrap();
    }

    #[test]
    fn incomplete_ftle_result_may_have_no_values() {
        let result = FtleResult {
            status: DiagnosticStatus::Incomplete,
            values: Vec::new(),
            time_window: 0.1,
            seed_spacing: 1.0,
            spatial_interpolation: "unavailable".into(),
            temporal_interpolation: "unavailable".into(),
            trajectory_integrator: "not run".into(),
            deformation_method: "not run".into(),
            integration_error: 0.0,
            interpolation_error: 0.0,
            convergence_delta: None,
        };
        result.validate().unwrap();
    }

    #[cfg(feature = "hdf5")]
    #[test]
    fn pdebench_sod6_fixture_is_ingested_when_available() {
        let Some(path) = std::env::var_os("SIGNALS_PDEBENCH_SOD6") else {
            return;
        };
        let dataset = hdf5_io::read_pdebench_sod6(path).unwrap();
        assert_eq!(dataset.origin, FlowDataOrigin::Simulated);
        assert_eq!(dataset.spatial_count(), 1024);
        assert_eq!(dataset.snapshot_count(), 201);
        assert_eq!(dataset.time_coordinates.len(), 202);
        assert_eq!(dataset.time_axis_policy, TimeAxisPolicy::PrefixByOne);
        assert!((dataset.snapshots[0].density[0] - 1.4).abs() < 1e-6);
        assert_eq!(dataset.snapshots[0].pressure[0], 1.0);
        assert_eq!(dataset.max_abs_velocity_x(), 0.0);
        assert_eq!(
            dataset.metadata.license_reference,
            "https://creativecommons.org/licenses/by/4.0/"
        );
    }
}
