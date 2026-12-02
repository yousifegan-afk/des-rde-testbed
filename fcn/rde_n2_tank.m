function [p, dm] = rde_n2_tank(m, mdot_vent, V, T, G, tab)
%RDE_N2_TANK  Pneumatic N2 tank NT (3.53 L corrected). Isothermal at ambient; consumption by the
%   ball-valve actuators is neglected (< 1 g per run); only the NRF vent drains it.
rho = m / V;
p = rde_interp2(tab.rho, tab.T, G.p, rho, T);
dm = -mdot_vent;
end
