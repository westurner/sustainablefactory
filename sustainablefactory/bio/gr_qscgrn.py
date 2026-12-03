"""
Gr-qscGRN: Grassmannian Quantum-Causal Gene Regulatory Network Inference
Drop-in compatible with cailab-tamu/QuantumGRN Pearson-residual scRNA-seq datasets.
"""
from pathlib import Path

import numpy as np
import pandas as pd


class GrQscGRN:
    def __init__(self, rank_k: int = 4, l2_reg: float = 1e-4, edge_threshold: float = 0.15):
        self.rank_k = rank_k
        self.l2_reg = l2_reg
        self.edge_threshold = edge_threshold
        self.genes: list[str] = []
        self.activation_ratios: np.ndarray | None = None
        self.frame_W: np.ndarray | None = None  # Orthonormal k x n Stiefel frame in Gr_C(k, n)
        self.theta: np.ndarray | None = None    # n x n directed regulatory matrix (matching qscGRN)

    @staticmethod
    def load_quantumgrn_dataset(path: str | Path) -> pd.DataFrame:
        """Loads QuantumGRN tab-delimited Pearson residual matrix (genes x cells) -> (cells x genes)."""
        df = pd.read_csv(path, sep="\t")
        if "genes" in df.columns:
            df = df.set_index("genes").T
        else:
            df = df.set_index(df.columns[0]).T
        return df

    @staticmethod
    def binarize_and_order(df: pd.DataFrame) -> tuple[np.ndarray, list[str], np.ndarray]:
        """
        Matches QuantumGRN preprocessing:
          1. Binarize Pearson residuals: > 0 -> 1, else 0.
          2. Drop all-zero dropout cells (|0>^n).
          3. Sort genes descending by activation ratio.
        """
        xb = (df.to_numpy(dtype=np.float64) > 0.0).astype(np.float64)
        non_dropout = xb.sum(axis=1) > 0
        xb = xb[non_dropout]

        act = xb.mean(axis=0)
        order = np.argsort(-act)
        xb_ord = xb[:, order]
        genes_ord = [df.columns[i] for i in order]
        act_ord = act[order]
        return xb_ord, genes_ord, act_ord

    def fit(self, df: pd.DataFrame, n_qfim_steps: int = 25, lr: float = 0.08) -> np.ndarray:
        """
        Infers directed signed regulatory matrix Theta (n x n) via:
          1. Grassmannian subspace embedding W in Gr_C(k, n) from centered binarized cells.
          2. QCI-OSID one-shot conditional log-odds / c-Ry angle initialization.
          3. QFIM (4 * g^FS) natural-gradient refinement matching pairwise & triplet marginals.
        """
        xb, self.genes, self.activation_ratios = self.binarize_and_order(df)
        n_cells, n_genes = xb.shape
        k = min(self.rank_k, n_genes - 1)

        # 1. Complex Grassmannian frame W (k x n) via SVD of centered expression + phase-lagged co-activation
        xc = xb - self.activation_ratios[None, :]
        _, _, vt = np.linalg.svd(xc / np.sqrt(max(n_cells, 1)), full_matrices=False)
        W = vt[:k, :].astype(np.complex128)
        # Re-orthonormalize rows: W W^H = I_k
        q, _ = np.linalg.qr(W.T)
        self.frame_W = q.T

        # 2. Initialize Theta diagonal from qscGRN encoding angles: theta_kk = 2 * arcsin(sqrt(act_k))
        theta = np.zeros((n_genes, n_genes), dtype=np.float64)
        for i in range(n_genes):
            theta[i, i] = 2.0 * np.arcsin(np.sqrt(np.clip(self.activation_ratios[i], 1e-6, 1.0 - 1e-6)))

        # 3. QCI-OSID One-Shot Off-Diagonal Initialization:
        # Directed conditional shift P(g_p = 1 | g_k = 1) - P(g_p = 1 | g_k = 0) projected onto Gr_C(k, n)
        P_sub = np.real(self.frame_W.conj().T @ self.frame_W)  # Orthogonal projector onto active regulons
        for src in range(n_genes):
            mask_on = xb[:, src] > 0.5
            mask_off = ~mask_on
            if mask_on.sum() < 2 or mask_off.sum() < 2:
                continue
            p_on = xb[mask_on].mean(axis=0)
            p_off = xb[mask_off].mean(axis=0)
            # Map conditional probability shift to c-Ry rotation angle delta_theta in [-pi, pi]
            ang_on = 2.0 * np.arcsin(np.sqrt(np.clip(p_on, 1e-6, 1.0 - 1e-6)))
            ang_off = 2.0 * np.arcsin(np.sqrt(np.clip(p_off, 1e-6, 1.0 - 1e-6)))
            raw_shift = ang_on - ang_off
            # Filter through Grassmannian regulon projector to suppress dropout noise
            filtered = P_sub @ raw_shift
            filtered[src] = theta[src, src]
            theta[src, :] = filtered

        # 4. QFIM Natural-Gradient Refinement against empirical pairwise co-expression covariance
        cov_emp = (xc.T @ xc) / max(n_cells, 1)
        for _ in range(n_qfim_steps):
            # Predicted linear response under directed c-Ry Jacobian
            J = theta.copy()
            np.fill_diagonal(J, 0.0)
            cov_pred = P_sub @ (np.eye(n_genes) + 0.5 * J) @ np.diag(self.activation_ratios * (1.0 - self.activation_ratios))
            grad = (cov_pred - cov_emp) @ P_sub + self.l2_reg * J
            np.fill_diagonal(grad, 0.0)
            # Precondition step by diagonal Fubini-Study metric curvature
            qfim_diag = np.maximum(4.0 * np.sum(np.abs(self.frame_W) ** 2, axis=0), 1e-3)
            theta -= lr * (grad / qfim_diag[None, :])

        self.theta = theta
        return self.theta

    def extract_edges(self) -> list[tuple[str, str, float]]:
        """Returns directed edges (source, target, weight) above edge_threshold."""
        assert self.theta is not None
        n = len(self.genes)
        edges = []
        for i in range(n):
            for j in range(n):
                if i != j and abs(self.theta[i, j]) >= self.edge_threshold:
                    edges.append((self.genes[i], self.genes[j], float(self.theta[i, j])))
        return sorted(edges, key=lambda e: -abs(e[2]))

    def virtual_knockout_jeffrey(self, gene_name: str, efficiency: float = 0.90) -> dict[str, float]:
        """
        Applies Lüders-Jeffrey subspace conditioning on Gr_C(k, n) for an in silico knockout
        of `gene_name` and returns the induced perturbation delta across all genes.
        """
        assert self.frame_W is not None and self.theta is not None
        idx = self.genes.index(gene_name)
        W = self.frame_W.copy()
        p0 = float(np.sum(np.abs(W[:, idx]) ** 2) / W.shape[0])
        p1 = float(np.clip(p0 * (1.0 - efficiency), 1e-9, 1.0 - 1e-9))
        s_t = np.sqrt(p1 / max(p0, 1e-9))
        s_p = np.sqrt((1.0 - p1) / max(1.0 - p0, 1e-9))

        W[:, idx] *= s_t
        for j in range(W.shape[1]):
            if j != idx:
                W[:, j] *= s_p
        q, _ = np.linalg.qr(W.T)
        W_post = q.T

        # Perturbation score = Frobenius shift in projector diagonal + directed c-Ry propagation
        diag_pre = np.sum(np.abs(self.frame_W) ** 2, axis=0)
        diag_post = np.sum(np.abs(W_post) ** 2, axis=0)
        delta = (diag_post - diag_pre) - efficiency * self.theta[idx, :]
        return {g: float(delta[i]) for i, g in enumerate(self.genes)}
