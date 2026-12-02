"""Thin pure-Python layer between MATLAB and CoolProp/Cantera.

CoolProp 8 exposes nanobind functions that MATLAB cannot call directly, so MATLAB calls these
plain Python functions instead. All inputs/outputs are floats or flat lists.
"""
import math
import CoolProp.CoolProp as CP


def props_si(out, in1, v1, in2, v2, fluid):
    """Vectorised PropsSI over equal-length lists v1, v2. Failed points return NaN."""
    res = []
    for a, b in zip(v1, v2):
        try:
            res.append(float(CP.PropsSI(out, in1, float(a), in2, float(b), fluid)))
        except Exception:
            res.append(math.nan)
    return res


def props1(out, fluid):
    return float(CP.PropsSI(out, fluid))


def grid_rhoT(fluid, rho, T, outs):
    """Return {out: flat list} over the rho x T grid, rho varying fastest (column-major, like MATLAB)."""
    res = {o: [] for o in outs}
    for t in T:
        for r in rho:
            for o in outs:
                try:
                    res[o].append(float(CP.PropsSI(o, 'D', float(r), 'T', float(t), fluid)))
                except Exception:
                    res[o].append(math.nan)
    return res


def comb_table(phis, pcs, T0=288.0):
    """CH4/O2 HP equilibrium (GRI-Mech 3.0). Returns flat lists, phi varying fastest."""
    import cantera as ct
    gas = ct.Solution('gri30.yaml')
    out = {'Tad': [], 'gam': [], 'R': [], 'cstar': []}
    for pc in pcs:
        for ph in phis:
            gas.TP = T0, float(pc)
            gas.set_equivalence_ratio(float(ph), 'CH4', 'O2')
            gas.equilibrate('HP')
            g = gas.cp_mass / gas.cv_mass
            R = ct.gas_constant / gas.mean_molecular_weight
            G = math.sqrt(g * (2.0 / (g + 1.0)) ** ((g + 1.0) / (g - 1.0)))
            out['Tad'].append(gas.T); out['gam'].append(g); out['R'].append(R)
            out['cstar'].append(math.sqrt(R * gas.T) / G)
    return out


def versions():
    import CoolProp
    try:
        import cantera
        cv = cantera.__version__
    except Exception:
        cv = ''
    return {'coolprop': CoolProp.__version__, 'cantera': cv}
