function p_act = rde_regulator(p_n, act, fa, p_reg, p_fail)
%RDE_REGULATOR  NRG pressure regulator feeding the RS solenoid valves. Output is the actuation
%   pressure available to the pneumatic ball valves. Needs actuator power (arming permission).
%   p_fail > 0 with fa = 1 injects a regulator failure (output limited to p_fail).
p_act = min(p_reg, max(p_n - 0.1e6, 0));
if fa && p_fail > 0
    p_act = min(p_act, p_fail);
end
if ~act, p_act = 0; end
end
