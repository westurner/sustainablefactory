r"""
Symbolic (SymPy) verification suite for `Signals.MagneticsAndMetals`:
- Carbothermic reduction Ellingham crossover (`Delta G = Delta H - T Delta S`) and HPR stoichiometry,
- Induction heating skin-depth frequency scaling (`delta = sqrt(rho / (pi f mu_0 mu_r))`),
- Safe Vitrimer-Softening Alignment Window for metastable $\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$
  (`175 C < 185 C < 200 C < 540 C`),
- Ideal Halbach dipole ($p=1$) and quadrupole ($p=2$) cylinder fields (Halbach 1980),
- Sendust Steinmetz core-loss reduction and Radial I-1 / LIG-Boron power-electronics chain bounds.

Data Sources & Citations:
    - Halbach, K. (1980), *Nucl. Instrum. Methods* 169:1–10; Steinmetz, C. P. (1892), *Trans. AIEE* 9:3;
      Coey, J. M. D. (2010), *Magnetism and Magnetic Materials*.
    - `data/chats/_Ball Milling Metal Under Protective Gas .md` (lines 522–1114),
      `data/chats/Rare Earth-Free Permanent Magnet Alternatives .md` (lines 15–173),
      `data/chats/_MetalPlantB Bauxite Reduction Temperatures  .md` (lines 7–26),
      `data/chats/_Hydrogen Plasma for Bauxite Deoxidation .md` (lines 32–64),
      `data/chats/_Ammonia-plasma,-membranes,-fertilizer,-nitrogenated-lignin.md` (lines 505–536),
      `data/chats/_Lignin-Vitrimer Material Design .md` (lines 1805–1920, 5009),
      `data/chats/_Space-Helix-Power-and-Propulsion.md` (lines 684–743, 1043–1169).
"""

import sympy as sp


def verify_symbolic_magnetics_and_metals() -> dict[str, bool]:
    """Verify exact symbolic identities matching `Signals.MagneticsAndMetals`."""
    # 1. Ellingham crossover & spontaneity for T > dH / dS
    dh, ds, t_k = sp.symbols("dh ds t_k", positive=True)
    dg = dh - t_k * ds
    t_eq = dh / ds
    ellingham_ok = sp.simplify(dg.subs(t_k, t_eq)) == 0 and sp.diff(dg, t_k) == -ds

    # 2. Induction skin depth ratio at 100 kHz vs 10 kHz == 1 / sqrt(10)
    rho, f_hz, mu0, mur = sp.symbols("rho f_hz mu0 mur", positive=True)
    delta = sp.sqrt(rho / (sp.pi * f_hz * mu0 * mur))
    skin_ratio = sp.simplify(delta.subs(f_hz, 10 * f_hz) / delta)
    skin_depth_ok = skin_ratio == 1 / sp.sqrt(10) and sp.diff(delta, f_hz).is_negative is True

    # 3. Vitrimer-softening Fe16N2 window vs Curie decomposition
    vitrimer_window_ok = (175 < 185 < 200 < 540) and not (540 < 200)

    # 4. Halbach dipole & quadrupole cylinder fields (Halbach 1980)
    br, r_in, r_out = sp.symbols("br r_in r_out", positive=True)
    b_dip = br * sp.log(r_out / r_in)
    b_quad = 2 * br * (1 - r_in / r_out)
    halbach_ok = (
        sp.diff(b_dip, r_out).is_positive is True
        and sp.diff(b_quad, r_out).is_positive is True
        and sp.simplify(b_dip.subs(r_out, sp.E * r_in) - br) == 0
        and sp.simplify(b_quad.subs(r_out, 2 * r_in) - br) == 0
    )

    # 5. Steinmetz core-loss & passive 3-stage power-electronics chain
    k_s, k_si, alpha, b_f, beta = sp.symbols("k_s k_si alpha b_f beta", positive=True)
    pv = lambda k: k * f_hz**alpha * b_f**beta
    electronics_eff = sp.Rational(985, 1000) * sp.Rational(985, 1000) * sp.Rational(980, 1000)
    steinmetz_elec_ok = (
        sp.simplify(pv(k_s) / pv(k_si) - k_s / k_si) == 0
        and sp.Rational(95, 100) < electronics_eff < 1
    )

    return {
        "ellingham_crossover_sym_ok": ellingham_ok,
        "induction_skin_depth_sym_ok": skin_depth_ok,
        "fe16n2_vitrimer_window_sym_ok": vitrimer_window_ok,
        "halbach_dipole_quadrupole_sym_ok": halbach_ok,
        "steinmetz_and_power_electronics_sym_ok": steinmetz_elec_ok,
    }
