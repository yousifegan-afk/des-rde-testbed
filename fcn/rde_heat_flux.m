function [q_c, q_t, G] = rde_heat_flux(burning, T_ad, mdot_t, A_th, Tw_c, Tw_t, fa, P, F)
%RDE_HEAT_FLUX  Wall heat flux at the chamber (z = 10 mm) and throat (z = 66 mm) stations:
%   q = Kh * (mdot / A)^0.8 * (eta_Taw * T_ad - T_wall), only while burning.
%   Kh fitted to the flight wall temperatures; the result (~2.6 MW/m2) is consistent with the
%   Goto 2019 heating correlation. fa with heatflux_mult injects a heat-load fault.
G = mdot_t / P.A_ch;
q_c = 0; q_t = 0;
if burning > 0.5
    Taw = P.eta_Taw * T_ad;
    hm = 1; if fa, hm = F.heatflux_mult; end
    q_c = hm * P.Kh_c  * G^0.8             * max(Taw - Tw_c, 0);
    q_t = hm * P.Kh_th * (mdot_t/A_th)^0.8 * max(Taw - Tw_t, 0);
end
end
