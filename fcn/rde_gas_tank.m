function [p, rho, dm, dT] = rde_gas_tank(m, T, mdot_out, V, hA, T_amb, G, tab)
%RDE_GAS_TANK  Propellant blowdown tank (FT for CH4; OTa-c manifolded for O2). [K22 Fig. 9, G23]
%   Real-gas mass and energy balance with states (m, T):
%     dm/dt = -mdot_out
%     m cv dT/dt = -mdot_out (p/rho - rho du/drho|T) + hA (T_amb - T)
%   p(rho, T), cv, du/drho from the CoolProp tables (G = tab.CH4 or tab.O2). V is the corrected
%   volume of G23 (tank plus piping to the fill valve): 9.64 L CH4, 26.2 L O2.
rho = m / V;
p = rde_interp2(tab.rho, tab.T, G.p, rho, T);
cv   = rde_interp2(tab.rho, tab.T, G.cv,   rho, T);
dudr = rde_interp2(tab.rho, tab.T, G.dudr, rho, T);
Q = hA * (T_amb - T);
dm = -mdot_out;
dT = (-mdot_out * (p/rho - rho*dudr) + Q) / (m * cv);
end
