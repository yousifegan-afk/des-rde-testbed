function pneu = rde_solenoid(cmd, p_act, p_open_min)
%RDE_SOLENOID  RS solenoid valve (RSa or RSb): passes N2 to its pair of pneumatic ball valves
%   (RSa -> RFa + ROa, RSb -> RFb + ROb) when energised and the supply can hold them open.
pneu = double(cmd > 0.5 && p_act >= p_open_min);
end
