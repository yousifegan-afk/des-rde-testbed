function M = rde_summary(R, P)
%RDE_SUMMARY  Key numbers from a run (burn averages, propellant used, peaks, outcome).
t = R.t; y = R.y; dt = median(diff(t));
burn = R.comb(:,1) > 0.5;
M.ignited = any(burn);
% burn duration as the paper defines it: chamber pressure above the light threshold while burning
M.burn_time = sum(burn & R.meas(:,8) > P.lim.pc_light) * dt;
if M.ignited
    M.t_ignition = t(find(burn,1)) - R.t_ign;           % relative to commanded ignition A
else
    M.t_ignition = NaN;
end
avg = @(v) mean(v(burn));
if M.ignited
    M.mdot_avg = avg(y(:,9)); M.phi_avg = avg(y(:,10)); M.pc_avg = avg(y(:,14));
    M.F_avg = avg(y(:,16)); M.Isp_avg = sum(y(burn,16))/(9.80665*sum(y(burn,9)));
    M.impulse = sum(y(burn,16))*dt;
    M.pple_f_avg = avg(y(:,11)); M.pple_o_avg = avg(y(:,13)); M.f_det_avg = avg(R.comb(:,4));
else
    [M.mdot_avg, M.phi_avg, M.pc_avg, M.F_avg, M.Isp_avg, M.impulse, M.pple_f_avg, M.pple_o_avg, M.f_det_avg] = deal(NaN);
end
M.m_f_used = sum(y(:,7))*dt; M.m_o_used = sum(y(:,8))*dt;
M.pc_peak = max(y(:,14)); M.Tc_peak = max(R.meas(:,10)); M.Tth_peak = max(R.meas(:,11));
M.abort_code = max(R.ctrl(:,11));
M.abort_text = rde_abort_text(M.abort_code);
M.final_state = R.ctrl(end,10);
w = R.comb(:,2);
i3 = find(burn & w == 3, 1, 'last'); i2 = find(burn & w == 2, 1, 'first');
if ~isempty(i3) && ~isempty(i2) && i2 > i3
    M.t_wave_switch = t(i2) - R.t_ign;
else
    M.t_wave_switch = NaN;
end
% flow start (plenum crosses 0.2 MPa), relative to ignition A
i = find(y(:,13) > 0.2e6, 1); if isempty(i), M.t_ox_start = NaN; else, M.t_ox_start = t(i) - R.t_ign; end
i = find(y(:,11) > 0.2e6, 1); if isempty(i), M.t_f_start = NaN; else, M.t_f_start = t(i) - R.t_ign; end
M.pb = P.pb;
end
