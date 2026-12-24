use serde::Serialize;

#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct SimulatorCatalogEntry {
    pub id: &'static str,
    pub cluster: &'static str,
    pub rust_source: &'static str,
    pub entry_point: &'static str,
    pub particlewavefluid_matches: &'static [&'static str],
    pub summary: &'static str,
}

/// Canonical clustered simulator catalog matching Section 4.8 of the build/buy spec paper.
pub fn simulator_catalog() -> Vec<SimulatorCatalogEntry> {
    vec![
        SimulatorCatalogEntry {
            id: "A1",
            cluster: "A. Circuit / Quantum / Soliton",
            rust_source: "tequila_simulator.rs",
            entry_point: "RustFastCircuit / analyze_grassmann_qci_state",
            particlewavefluid_matches: &["quantumcircuitsim", "oamsolitonsim"],
            summary: "Sparse Plucker, Fredkin/CSWAP, Rydberg blockade, Kerr, causal do(X), QFIM QNG",
        },
        SimulatorCatalogEntry {
            id: "A2",
            cluster: "A. Circuit / Quantum / Soliton",
            rust_source: "carbon_qc_tc.rs",
            entry_point: "simulate_rgo_polycbd_ptc_and_rtg_floquet_dtc",
            particlewavefluid_matches: &["quantumfluidsim", "longitudinallasersim"],
            summary: "rGO-polyCBD PTC/DTC k-gap + LHAT-v2 SHG-OPA recovery + QCI-NCM MBR",
        },
        SimulatorCatalogEntry {
            id: "A3",
            cluster: "A. Circuit / Quantum / Soliton",
            rust_source: "soliton_bus_arch.rs",
            entry_point: "simulate_soliton_bus",
            particlewavefluid_matches: &["solitonbuscircuitsim", "oamsolitonsim", "quantumcircuitsim"],
            summary: "7-stage Soliton Bus (QNIC/CORDIC/CROW/Semi-Dirac Tautochrone/CO2-XPM/LHAT-LIF) + M0-M8 OAM/OSID taps",
        },
        SimulatorCatalogEntry {
            id: "B1",
            cluster: "B. 3D Thermo-Magnetic & Plasma",
            rust_source: "welding_3d.rs",
            entry_point: "CoupledThermoMagneticReactorSim",
            particlewavefluid_matches: &["thermalloopsim", "railheatsim", "halbachlinearmotor"],
            summary: "3D Cattaneo-Vernotte G-DDF-TEM thermal splats + Halbach dipole torques",
        },
        SimulatorCatalogEntry {
            id: "B2",
            cluster: "B. 3D Thermo-Magnetic & Plasma",
            rust_source: "fusion_reactor_3d.rs",
            entry_point: "FusionReactorSim3D",
            particlewavefluid_matches: &["frcfusionsim"],
            summary: "3D FRC/Tokamak/Mirror magnetic confinement + colliding plasmoids",
        },
        SimulatorCatalogEntry {
            id: "B3",
            cluster: "B. 3D Thermo-Magnetic & Plasma",
            rust_source: "wakefield_reactor.rs",
            entry_point: "WakefieldReactorSim3D",
            particlewavefluid_matches: &["spacetieaccelerator", "frcfusionsim"],
            summary: "3D wakefield plasma + 9-ch triple-Schubert QFIM + p-B11 yield proxy",
        },
        SimulatorCatalogEntry {
            id: "C1",
            cluster: "C. Wave / Optics / Time-Crystal",
            rust_source: "time_crystals.rs",
            entry_point: "simulate_segal_2026_time_reflection_fdtd",
            particlewavefluid_matches: &["waveinterferencesim", "phasesignalsim"],
            summary: "1D Yee leapfrog (D, B) FDTD optical time-reflection & Floquet PTC/DTC",
        },
        SimulatorCatalogEntry {
            id: "C2",
            cluster: "C. Wave / Optics / Time-Crystal",
            rust_source: "superradiance.rs",
            entry_point: "simulate_grassmannian_maxwell_bloch_sit_and_enz",
            particlewavefluid_matches: &["longitudinallasersim", "twistorspinortrainer"],
            summary: "Gimbal-lock-free CP1/ENZ Maxwell-Bloch 2pi SIT & Dicke superabsorption",
        },
        SimulatorCatalogEntry {
            id: "C3",
            cluster: "C. Wave / Optics / Time-Crystal",
            rust_source: "stratton_chu_fdtd.rs",
            entry_point: "run_stratton_chu_fdtd_audit / run_stratton_chu_extensions_audit / run_e_rel_zero_ladder",
            particlewavefluid_matches: &["waveinterferencesim", "longitudinallasersim"],
            summary: "Klein-quadric 3D Stratton-Chu, Kottler/Franz (1.40e-16), GL-8x8 (3.95e-12), chiral F_+/F_-, square self-term, 2x2 CN-Bateman Drude/ENZ ADE",
        },
        SimulatorCatalogEntry {
            id: "C4",
            cluster: "C. Wave / Optics / Time-Crystal",
            rust_source: "turner_model_19.rs",
            entry_point: "run_turner_model_19_audit",
            particlewavefluid_matches: &["waveinterferencesim", "amplitudegravitysim"],
            summary: "Turner Models -19a-19b- scalar diffraction (Fraunhofer/FK/RS-I/RS-II), tan^2(theta/2), chiral pi-complementarity, 3-4-5 DDF visibility",
        },
        SimulatorCatalogEntry {
            id: "D1",
            cluster: "D. Bio-Circuit Oscillator",
            rust_source: "bio/repressilator_plabic_vrc.rs",
            entry_point: "Gr24RepressilatorSim",
            particlewavefluid_matches: &[],
            summary: "3-gene repressilator RK4 Hill-ODE on Gr_C(2,4) + Jeffrey CRISPRi",
        },
    ]
}

/// All 19 simulator keys defined in `src/particlewavefluid/src/subwaysim2/docs/schemas/simulators.defaults.json`.
pub const PARTICLEWAVEFLUID_SIM_KEYS: &[&str] = &[
    "subwaysim2",
    "waveinterferencesim",
    "simpleattractorsim",
    "sqgblackholesim",
    "ddfblackholesim",
    "frcfusionsim",
    "amplitudegravitysim",
    "ftlelabsim",
    "phasesignalsim",
    "thermalloopsim",
    "quantumfluidsim",
    "quantumcircuitsim",
    "solitonbuscircuitsim",
    "twistorspinortrainer",
    "longitudinallasersim",
    "oamsolitonsim",
    "railheatsim",
    "railtiesim",
    "halbachlinearmotor",
    "spacetieaccelerator",
];
