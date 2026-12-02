function c = rde_chamber(mdot_f, mdot_o, T_f, T_o, burn, A_th, P)
%RDE_CHAMBER  Annular detonation chamber, quasi-steady.
%   Burning:  pc = mdot_t * eta_c* * c*(phi, pc) / A_th, iterated because c* depends on pc;
%             c*, gamma (frozen) and T_ad from the Cantera CH4/O2 equilibrium tables.  [G23]
%             Throat tap pressure pth = k_th * pc (fitted to Fig. 9b).
%   Not burning: choked or subsonic flow of the cold mixture through the throat to the
%             back pressure (gives the pre-ignition chamber pressure of the cold flow).
%   Returns struct c: mdot_t phi burning pc pth gam T_ad cstar.
mdot_t = mdot_f + mdot_o;
phi = 0;
if mdot_o > 1e-6, phi = (mdot_f / mdot_o) * P.OF_st; end
burning = burn > 0.5 && mdot_f > 0.5*P.mf_min && mdot_o > 0.5*P.mo_min;
pb = P.pb;
T_ad = 0; gam = 1.35; cstar = 0;
if burning
    phc = min(max(phi, P.tab.phi(1)), P.tab.phi(end));
    pc = 0.25e6;
    for it = 1:6
        pq = min(max(pc, P.tab.pc(1)), P.tab.pc(end));
        cstar = P.eta_cstar * rde_interp2(P.tab.phi, P.tab.pc, P.tab.cstar, phc, pq);
        pc = mdot_t * cstar / A_th;
    end
    pq  = min(max(pc, P.tab.pc(1)), P.tab.pc(end));
    gam  = rde_interp2(P.tab.phi, P.tab.pc, P.tab.gam, phc, pq);
    T_ad = rde_interp2(P.tab.phi, P.tab.pc, P.tab.Tad, phc, pq);
    pth = P.k_th * pc;
else
    if mdot_t > 1e-7
        Rm = (mdot_f*P.R_f + mdot_o*P.R_o)/mdot_t;
        gm = (mdot_f*P.gam_f + mdot_o*P.gam_o)/mdot_t;
        Tm = (mdot_f*T_f + mdot_o*T_o)/mdot_t;
        pc = local_pc_cold(mdot_t, Tm, Rm, gm, A_th, max(pb, 1));
        gam = gm;                      % cold-gas mixture (used for the cold-flow thrust)
    else
        pc = max(pb, 1);
    end
    pth = pc;
end
c.mdot_t = mdot_t; c.phi = phi; c.burning = double(burning); c.pc = pc; c.pth = pth;
c.gam = gam; c.T_ad = T_ad; c.cstar = cstar;
end

function pc = local_pc_cold(mdot, T0, R, g, A, pb)
lo = pb; hi = pb + 50e6;
for k = 1:50
    mid = 0.5*(lo+hi);
    if rde_nozzle_flow(mid, pb, T0, R, g, A) < mdot, lo = mid; else, hi = mid; end
end
pc = 0.5*(lo+hi);
end
