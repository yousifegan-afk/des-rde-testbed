function mdot = rde_vent(cmd, act, p_n, A_vent, R, T)
%RDE_VENT  NRF N2 vent valve (opens only after the experiment), choked discharge.
mdot = 0;
if cmd > 0.5 && act
    gN = 1.4;
    mdot = 0.8 * A_vent * p_n * sqrt(gN*(2/(gN+1))^((gN+1)/(gN-1))) / sqrt(R*T);
end
end
