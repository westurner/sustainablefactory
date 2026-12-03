"""
Sato Grassmannian Gr_{>=0}(k,n) 2-Component AKNS / NLS N-Soliton Solver
Application: Davydov Amide-I Vibrational Solitons & Alpha-Helix Hydrogen-Bond Nucleation
"""
import numpy as np


class SatoAknsDavydovSolver:
    def __init__(self, lambdas: list[complex], norms: list[complex], chi_hb: float = 62e-12, w_spring: float = 13.0):
        """
        lambdas: N spectral eigenvalues lambda_j = xi_j + i*eta_j (eta_j > 0)
                 xi_j sets soliton group velocity v_j = -2*xi_j; eta_j sets amplitude/width
        norms:   N complex norming constants c_j encoding initial position & phase on Gr_C(N, 2N)
        chi_hb:  Davydov exciton-phonon coupling (N, ~62 pN for peptide H-bond)
        w_spring: H-bond spine spring constant (N/m, ~13 N/m)
        """
        self.lambdas = np.asarray(lambdas, dtype=np.complex128)
        self.norms = np.asarray(norms, dtype=np.complex128)
        self.N = len(self.lambdas)
        self.chi_hb = chi_hb
        self.w_spring = w_spring

    def evaluate_field(self, x: np.ndarray, t: float) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        """
        Evaluates exact N-soliton amide-I amplitude psi(x,t), Hirota tau-function |tau(x,t)|,
        and peptide-spine H-bond compression strain -du/dx(x,t) via the AKNS Gram determinant.
        """
        psi = np.zeros_like(x, dtype=np.complex128)
        tau_abs = np.zeros_like(x, dtype=np.float64)

        lam = self.lambdas
        lam_conj = np.conj(lam)
        # Precompute Cauchy denominator matrix 1 / (lambda_j - lambda_k^*)
        cauchy = 1.0 / (lam[:, None] - lam_conj[None, :])

        for idx, xv in enumerate(x):
            # Phase exponents theta_j(x,t) = i*(lambda_j * x + 2 * lambda_j^2 * t)
            e_vec = np.sqrt(self.norms) * np.exp(1j * (lam * xv + 2.0 * (lam ** 2) * t))
            e_conj = np.conj(e_vec)

            # Gram matrix M_{jk} = (e_j * e_k^*) / (lambda_j - lambda_k^*)
            M = (e_vec[:, None] * e_conj[None, :]) * cauchy
            I_plus_MM = np.eye(self.N, dtype=np.complex128) + M @ M.conj().T

            # Hirota tau-function tau = det(I + M M^H)
            tau = np.linalg.det(I_plus_MM)
            tau_abs[idx] = np.abs(tau)

            # Bordered Sato determinant for the Baker-Akhiezer potential:
            # Because M is skew-Hermitian (M^H = -M), the Zakharov-Shabat Schur complement
            # uses (I + M @ M.conj())^{-1} e_vec, preserving exact L^2 norm 4 * sum(eta_j).
            sol = np.linalg.solve(np.eye(self.N, dtype=np.complex128) + M @ M.conj(), e_vec)
            psi[idx] = 2j * np.dot(e_vec, sol)

        # Peptide-spine hydrogen-bond compression strain -du/dx proportional to |psi|^2
        hb_strain = (self.chi_hb / self.w_spring) * (np.abs(psi) ** 2)
        return psi, tau_abs, hb_strain

def run_helix_nucleation_demo():
    # Two counter-propagating amide-I solitons colliding at the center of a 40-residue alpha-helix
    solver = SatoAknsDavydovSolver(
        lambdas=[-0.35 + 0.65j, 0.35 + 0.55j],
        norms=[1.0 + 0.0j, 1.0 + 0.0j],
    )
    x_grid = np.linspace(-12.0, 12.0, 241)
    dx = x_grid[1] - x_grid[0]

    for t in [0.0, 2.5, 5.0]:
        psi, _, strain = solver.evaluate_field(x_grid, t)
        l2_norm = np.sum(np.abs(psi) ** 2) * dx  # Conserved total amide-I exciton number
        peak_strain = np.max(strain)
        print(f"t={t:4.1f} ps | Conserved Exciton Norm={l2_norm:.6f} | Peak H-bond Strain={peak_strain:.3e}")

if __name__ == "__main__":
    run_helix_nucleation_demo()
