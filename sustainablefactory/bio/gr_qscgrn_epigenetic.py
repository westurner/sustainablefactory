"""
BIO-QCI-08: Multiscale QCI-GXC (BIO-QCI-03) -> Gr-qscGRN (BIO-QCI-07) Bridge
Predicts single-cell transcriptional responses to CpG methylation via
ab initio ddG_bind -> Hill occupancy -> Lüders-Jeffrey conditioning on Gr_C(k, n).
"""
from dataclasses import dataclass

import numpy as np

from sustainablefactory.bio.gr_qscgrn import GrQscGRN

R_KCAL_MOL_K = 1.98720425864083e-3  # Gas constant in kcal / (mol * K)

@dataclass
class EpigeneticPerturbationResult:
    tf_gene: str
    ddg_kcal_mol: float
    kd_ratio: float
    occupancy_ratio: float
    jeffrey_efficiency: float
    stiefel_error: float
    delta_expression: dict[str, float]

def ddg_to_occupancy_ratio(
    ddg_kcal_mol: float,
    tf_conc_ratio: float = 1.0,
    hill_n: float = 2.0,
    temp_k: float = 310.15,
) -> tuple[float, float]:
    """
    Converts QCI-GXC binding free-energy shift ddG_bind (kcal/mol) into:
      - kd_ratio = Kd(5mC) / Kd(C) = exp(ddG / RT)
      - occupancy_ratio = f_occ(5mC) / f_occ(C)
    """
    kd_ratio = float(np.exp(ddg_kcal_mol / (R_KCAL_MOL_K * temp_k)))
    c_n = tf_conc_ratio ** hill_n
    occ_ratio = float((1.0 + c_n) / (kd_ratio ** hill_n + c_n))
    return kd_ratio, occ_ratio

class EpigeneticGrQscGRN(GrQscGRN):
    def epigenetic_perturbation_jeffrey(
        self,
        tf_gene: str,
        ddg_kcal_mol: float,
        target_genes: list[str] | None = None,
        tf_conc_ratio: float = 1.0,
        hill_n: float = 2.0,
        temp_k: float = 310.15,
    ) -> EpigeneticPerturbationResult:
        """
        Applies an ab initio QCI-GXC methylated TF-DNA affinity shift (ddG_bind)
        to the inferred Gr_C(k, n) causal model via Lüders-Jeffrey conditioning.

        - If `target_genes` is None: global methylation across all promoters bound by `tf_gene`.
        - If `target_genes` is provided: locus-specific CpG methylation on those target promoters.
        """
        assert self.frame_W is not None and self.theta is not None, "Call .fit(df) first."
        tf_idx = self.genes.index(tf_gene)
        kd_ratio, occ_ratio = ddg_to_occupancy_ratio(
            ddg_kcal_mol=ddg_kcal_mol,
            tf_conc_ratio=tf_conc_ratio,
            hill_n=hill_n,
            temp_k=temp_k,
        )
        eff_jeffrey = 1.0 - occ_ratio  # >0: repression; <0: methyl-reader recruitment; 0: neutral

        W = self.frame_W.copy()
        n_genes = W.shape[1]

        # Exact identity short-circuit for neutral ddG = 0.0
        if abs(eff_jeffrey) < 1e-15:
            stiefel_err = float(np.linalg.norm(W @ W.conj().T - np.eye(W.shape[0])))
            return EpigeneticPerturbationResult(
                tf_gene=tf_gene,
                ddg_kcal_mol=ddg_kcal_mol,
                kd_ratio=kd_ratio,
                occupancy_ratio=occ_ratio,
                jeffrey_efficiency=0.0,
                stiefel_error=stiefel_err,
                delta_expression={g: 0.0 for g in self.genes},
            )

        # Build multi-channel diagonal Jeffrey weights w in R_{>0}^n
        weights = np.ones(n_genes, dtype=np.float64)
        if target_genes is None:
            # Global TF-channel conditioning
            p0 = float(np.sum(np.abs(W[:, tf_idx]) ** 2) / W.shape[0])
            p1 = float(np.clip(p0 * occ_ratio, 1e-9, 1.0 - 1e-9))
            s_t = np.sqrt(p1 / max(p0, 1e-9))
            s_p = np.sqrt((1.0 - p1) / max(1.0 - p0, 1e-9))
            weights[:] = s_p
            weights[tf_idx] = s_t
            target_mask = np.ones(n_genes, dtype=np.float64)
        else:
            # Locus-specific promoter methylation: condition only the designated target channels
            target_indices = [self.genes.index(g) for g in target_genes]
            target_mask = np.zeros(n_genes, dtype=np.float64)
            for idx in target_indices:
                target_mask[idx] = 1.0
                p0 = float(np.sum(np.abs(W[:, idx]) ** 2) / W.shape[0])
                # Modulate target channel by signed TF->target coupling direction
                sign_edge = np.sign(self.theta[tf_idx, idx]) if abs(self.theta[tf_idx, idx]) > 1e-9 else 1.0
                eff_local = 1.0 - (1.0 - occ_ratio) * sign_edge
                p1 = float(np.clip(p0 * max(eff_local, 1e-6), 1e-9, 1.0 - 1e-9))
                weights[idx] = np.sqrt(p1 / max(p0, 1e-9))

        # Apply Lüders-Jeffrey column scaling + QR Stiefel re-orthonormalization
        W_scaled = W * weights[None, :]
        q, _ = np.linalg.qr(W_scaled.T)
        W_post = q.T
        stiefel_err = float(np.linalg.norm(W_post @ W_post.conj().T - np.eye(W_post.shape[0])))

        # Induced single-cell transcriptional delta = subspace projector shift - eff_jeffrey * Theta[tf, :]
        diag_pre = np.sum(np.abs(self.frame_W) ** 2, axis=0)
        diag_post = np.sum(np.abs(W_post) ** 2, axis=0)
        delta_vec = (diag_post - diag_pre) - eff_jeffrey * (self.theta[tf_idx, :] * target_mask)

        return EpigeneticPerturbationResult(
            tf_gene=tf_gene,
            ddg_kcal_mol=ddg_kcal_mol,
            kd_ratio=kd_ratio,
            occupancy_ratio=occ_ratio,
            jeffrey_efficiency=eff_jeffrey,
            stiefel_error=stiefel_err,
            delta_expression={g: float(delta_vec[i]) for i, g in enumerate(self.genes)},
        )
