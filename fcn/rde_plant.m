function [dx, y] = rde_plant(x, u, P)
%RDE_PLANT  DES-RDE plant as one function: the reference simulation's copy of the Simulink
%   FeedSystem and Engine subsystems. Both call the same component functions:
%     rde_gas_tank, rde_n2_tank, rde_regulator, rde_solenoid, rde_valve, rde_pair,
%     rde_line_orifice, rde_vent (feed system, Kawasaki Fig. 9) and rde_engine.
%
%   [dx, y] = rde_plant(x, u, P)
%     x  state vector (layout: rde_index)
%     u  inputs [cmd_RSa cmd_RSb cmd_F2a cmd_F2b cmd_O2a cmd_O2b cmd_NRF act_power burn fault_active]
%     y  physical outputs (rde_signal_names('phys'), 41 signals)
I = P.idx;
fa  = u(10) > 0.5 && P.fault.enabled > 0.5;
act = u(8) > 0.5;

%% tanks
[p_tf, rho_f, ~, ~] = rde_gas_tank(x(I.m_f), x(I.T_f), 0, P.V_f, P.hA_f, P.T_amb, P.tab.CH4, P.tab);
[p_to, rho_o, ~, ~] = rde_gas_tank(x(I.m_o), x(I.T_o), 0, P.V_o, P.hA_o, P.T_amb, P.tab.O2, P.tab);
[p_n, ~] = rde_n2_tank(x(I.m_n), 0, P.V_n, P.T_amb, P.tab.N2, P.tab);
T_f = x(I.T_f); T_o = x(I.T_o);

%% actuation: NRG regulator, RSa / RSb solenoids
p_fail = 0; if fa, p_fail = P.fault.p_act_fail; end
p_act = rde_regulator(p_n, act, fa, P.p_reg, p_fail);
pneuA = rde_solenoid(u(1), p_act, P.p_open_min);
pneuB = rde_solenoid(u(2), p_act, P.p_open_min);

%% valves: 1 F2a 2 F2b 3 O2a 4 O2b (motor)  5 RFa 6 RFb 7 ROa 8 ROb (pneumatic)
xv  = x(I.v);
tgt = [u(3); u(4); u(5); u(6); pneuA; pneuB; pneuA; pneuB];
pow = [act; act; act; act; true; true; true; true];
dxv = zeros(8,1);
for k = 1:8
    mode = 0; if fa, mode = P.fault.valve_mode(k); end
    dxv(k) = rde_valve(xv(k), tgt(k), pow(k), P.stroke(k), P.tau_v, mode);
end
xc  = min(max(xv, 0), 1);
x_f = rde_pair(xc(1), xc(2)) * rde_pair(xc(5), xc(6));
x_o = rde_pair(xc(3), xc(4)) * rde_pair(xc(7), xc(8));

%% lines, filters, orifices (Eq. 2); check valves RFC / ROC pass forward flow only
[mdot_f, pt_f] = rde_line_orifice(p_tf, rho_f, x_f, P.Cm_f, P.A_ori_f, P.gam_f, P.R_f, T_f, P.k_line_f);
[mdot_o, pt_o] = rde_line_orifice(p_to, rho_o, x_o, P.Cm_o, P.A_ori_o, P.gam_o, P.R_o, T_o, P.k_line_o);

%% engine
[dTwc, dTwt, dTCc, dTCt, e] = rde_engine(mdot_f, mdot_o, T_f, T_o, u(9), fa, ...
    x(I.Twc), x(I.Twt), x(I.TCc), x(I.TCt), P);

%% tank derivatives (need the outflows)
[~, ~, dm_f, dT_f] = rde_gas_tank(x(I.m_f), T_f, mdot_f, P.V_f, P.hA_f, P.T_amb, P.tab.CH4, P.tab);
[~, ~, dm_o, dT_o] = rde_gas_tank(x(I.m_o), T_o, mdot_o, P.V_o, P.hA_o, P.T_amb, P.tab.O2, P.tab);
mdot_vent = rde_vent(u(7), act, p_n, P.A_vent, P.R_n, P.T_amb);
[~, dm_n] = rde_n2_tank(x(I.m_n), mdot_vent, P.V_n, P.T_amb, P.tab.N2, P.tab);

%% assemble
dx = zeros(P.nx,1);
dx(I.m_f) = dm_f;  dx(I.T_f) = dT_f;
dx(I.m_o) = dm_o;  dx(I.T_o) = dT_o;
dx(I.m_n) = dm_n;
dx(I.v)   = dxv;
dx(I.Twc) = dTwc;  dx(I.Twt) = dTwt;
dx(I.TCc) = dTCc;  dx(I.TCt) = dTCt;
y = rde_assemble_y(p_tf, p_to, pt_f, pt_o, T_f, T_o, mdot_f, mdot_o, e, ...
    x(I.Twc), x(I.TCc), x(I.TCt), p_act, x_f, x_o, xc, p_n, P.pb);
end
