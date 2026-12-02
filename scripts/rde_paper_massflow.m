function M = rde_paper_massflow(R, P, use_coolprop)
%RDE_PAPER_MASSFLOW  Mass flow and equivalence ratio worked out from the DAQ channels exactly as
%   Goto et al. 2023 did (Sec. II, Eqs. 1-2, Table 1), instead of reading the plant's true flow.
%
%   1. Propellant used, Eq. 1:  dm = V (rho_before - rho_after), rho(p_t, T_t) from the measured tank
%      pressure and temperature (paper: REFPROP; here: CoolProp, the same reference equations of state).
%      'before' = mean of the 0.5 s before the valves open; 'after' = mean of the last 0.5 s of the
%      record (the gas mass is fixed once the valves are closed).
%   2. Valve-open duration t_ope from the logged valve commands (RS solenoid and motor valve both on).
%   3. Eq. 2 with the measured p_t and T_t:  mdot(t) = Cm p_t A_ori Psi(gamma) / sqrt(R T_t),
%      with Cm chosen so that the integral of mdot over t_ope equals dm.
%   4. phi = (mdot_f / mdot_o) * (O/F)_st.
%
%   M = rde_paper_massflow(R, P)        R from rde_collect / rde_run, P parameters
%   M = rde_paper_massflow(R, P, false) use the property tables instead of calling CoolProp
if nargin < 3, use_coolprop = true; end
t = R.t(:); dt = median(diff(t));
pt = {R.meas(:,1), R.meas(:,2)};           % pt,f  pt,o  [Pa]   (DAQ)
Tt = {R.meas(:,3), R.meas(:,4)};           % Tt,f  Tt,o  [K]
vc = R.ctrl(:,1:7);                        % [RSa RSb F2a F2b O2a O2b NRF] as logged by the controller
rs = vc(:,1) > 0.5 | vc(:,2) > 0.5;
open = {rs & (vc(:,3) > 0.5 | vc(:,4) > 0.5), rs & (vc(:,5) > 0.5 | vc(:,6) > 0.5)};
fluid = {'Methane', 'Oxygen'}; gasT = {'CH4', 'O2'};
V = [P.V_f P.V_o]; A = [P.A_ori_f P.A_ori_o]; g = [P.gam_f P.gam_o]; Rg = [P.R_f P.R_o];
M.method = 'Goto 2023 Eqs. 1-2 applied to the simulated DAQ channels';
M.coolprop = false;
if use_coolprop
    try
        rde_cp('D', 'P', 1e6, 'T', 290, 'Methane');
        M.coolprop = true;
    catch
        M.coolprop = false;
    end
end
nw = max(1, round(0.5/dt));
mdot = zeros(numel(t), 2);
names = {'f', 'o'};
for j = 1:2
    s = names{j};
    i0 = find(open{j}, 1); i1 = find(open{j}, 1, 'last');
    if isempty(i0)
        M.(['dm_' s]) = 0; M.(['t_ope_' s]) = 0; M.(['Cm_' s]) = NaN;
        continue
    end
    ib = max(1, i0-nw):i0-1;  ia = numel(t)-nw+1:numel(t);
    pb = mean(pt{j}(ib)); Tb = mean(Tt{j}(ib));
    pa = mean(pt{j}(ia)); Ta = mean(Tt{j}(ia));
    if M.coolprop
        rb = rde_cp('D', 'P', pb, 'T', Tb, fluid{j}); ra = rde_cp('D', 'P', pa, 'T', Ta, fluid{j});
    else
        rb = rde_rho_pT(P.tab, gasT{j}, pb, Tb); ra = rde_rho_pT(P.tab, gasT{j}, pa, Ta);
    end
    dm = V(j) * (rb - ra);
    Psi = sqrt(g(j) * (2/(g(j)+1))^((g(j)+1)/(g(j)-1)));
    k = false(size(t)); k(i0:i1) = true;
    base = zeros(size(t));
    base(k) = pt{j}(k) * A(j) * Psi ./ sqrt(Rg(j) * Tt{j}(k));
    Cm = dm / (sum(base) * dt);
    mdot(:,j) = Cm * base;
    M.(['p_before_' s]) = pb; M.(['T_before_' s]) = Tb;
    M.(['p_after_' s]) = pa;  M.(['T_after_' s]) = Ta;
    M.(['dm_' s]) = dm;
    M.(['t_ope_' s]) = (i1 - i0 + 1) * dt;
    M.(['Cm_' s]) = Cm;
end
M.t = t;
M.mdot_f = mdot(:,1); M.mdot_o = mdot(:,2); M.mdot_t = mdot(:,1) + mdot(:,2);
M.phi = zeros(size(t));
k = M.mdot_o > 1e-4;
M.phi(k) = M.mdot_f(k) ./ M.mdot_o(k) * P.OF_st;
% averages over the combustion period as the paper states them (chamber pressure above the light level)
burn = R.meas(:,8) > P.lim.pc_light & R.comb(:,1) > 0.5;
if any(burn)
    M.mdot_avg = mean(M.mdot_t(burn)); M.phi_avg = mean(M.phi(burn));
else
    M.mdot_avg = NaN; M.phi_avg = NaN;
end
% plant truth for comparison (not available to the paper)
M.true_dm_f = sum(R.y(:,7)) * dt; M.true_dm_o = sum(R.y(:,8)) * dt;
M.true_mdot_avg = mean(R.y(burn,9));
M.plant_Cm_f = P.Cm_f; M.plant_Cm_o = P.Cm_o;
end
