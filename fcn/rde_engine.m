function [dTwc, dTwt, dTCc, dTCt, e] = rde_engine(mdot_f, mdot_o, T_f, T_o, burn, fa, Twc, Twt, TCc, TCt, P)
%RDE_ENGINE  The RDE as one function: the reference simulation's copy of the Simulink RDE
%   subsystem. Both call the same component functions:
%     rde_engine_areas, rde_chamber, rde_nozzle, rde_plenum (fuel f1, fuel f2, O2),
%     rde_heat_flux, rde_wall_station (chamber z = 10 mm, throat z = 66 mm).
%   Output struct e: pc pth pple_f1 pple_f2 pple_o F Isp CF sep q_c q_t T_ad gam cstar G phi mdot_t burning.
[A_th, A_if, A_io] = rde_engine_areas(fa, P, P.fault);
c = rde_chamber(mdot_f, mdot_o, T_f, T_o, burn, A_th, P);
[F, CF, sep, Isp] = rde_nozzle(c.pc, c.gam, A_th, c.mdot_t, c.burning, P);
s_f = 0; s_o = 0;
if c.burning > 0.5, s_f = P.s_blk_f; s_o = P.s_blk_o; end
% fuel enters two plenums (f1, f2), each feeding one of the two fuel holes of every triplet
pple_f1 = rde_plenum(P.split_f1 * mdot_f, c.pc, P.Cd_inj_f1, 0.5*A_if, P.R_f, T_f, P.gam_f, s_f);
pple_f2 = rde_plenum((1 - P.split_f1) * mdot_f, c.pc, P.Cd_inj_f2, 0.5*A_if, P.R_f, T_f, P.gam_f, s_f);
pple_o  = rde_plenum(mdot_o, c.pc, P.Cd_inj_o, A_io, P.R_o, T_o, P.gam_o, s_o);
[q_c, q_t, G] = rde_heat_flux(c.burning, c.T_ad, c.mdot_t, A_th, Twc(1), Twt(1), fa, P, P.fault);
[dTwc, dTCc] = rde_wall_station(Twc, TCc, q_c, P);
[dTwt, dTCt] = rde_wall_station(Twt, TCt, q_t, P);
e.pc = c.pc; e.pth = c.pth; e.pple_f1 = pple_f1; e.pple_f2 = pple_f2; e.pple_o = pple_o;
e.F = F; e.Isp = Isp; e.CF = CF; e.sep = sep; e.q_c = q_c; e.q_t = q_t;
e.T_ad = c.T_ad; e.gam = c.gam; e.cstar = c.cstar; e.G = G; e.phi = c.phi; e.mdot_t = c.mdot_t;
e.burning = c.burning;
end
