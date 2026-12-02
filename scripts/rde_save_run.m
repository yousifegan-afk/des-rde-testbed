function rde_save_run(R, P)
%RDE_SAVE_RUN  Write CSV logs, events and summary for a run.
d = R.outdir;
t = R.t - R.t_ign;
[nm, un] = rde_signal_names('meas');
local_csv(fullfile(d,'daq_lowrate.csv'), [R.t t R.meas], [{'t_sim [s]','t_from_ignition [s]'} strcat(nm,' [',un,']')]);
[nm, un] = rde_signal_names('phys');
local_csv(fullfile(d,'physical.csv'), [R.t t R.y], [{'t_sim [s]','t_from_ignition [s]'} strcat(nm,' [',un,']')]);
k = R.imu_new > 0.5;
[ni, ui] = rde_signal_names('imu');
local_csv(fullfile(d,'imu.csv'), [R.t(k) t(k) R.imu(k,:)], [{'t_sim [s]','t_from_ignition [s]'} strcat(ni,' [',ui,']')]);
HF = R.heat; ks = 1:10:numel(HF.t);
local_csv(fullfile(d,'heatflux.csv'), [HF.t(ks) HF.t(ks)-R.t_ign HF.q_c(ks)/1e6 HF.q_th(ks)/1e6 HF.T_meas_c(ks) HF.T_fit_c(ks) HF.T_meas_th(ks) HF.T_fit_th(ks)], ...
    {'t_sim [s]','t_from_ignition [s]','q_w_c [MW/m2]','q_w_th [MW/m2]','Tc_meas [K]','Tc_fit [K]','Tth_meas [K]','Tth_fit [K]'});
[nc, uc] = rde_signal_names('ctrl'); [nb, ub] = rde_signal_names('comb');
local_csv(fullfile(d,'control.csv'), [R.t t R.ctrl R.comb], ...
    [{'t_sim [s]','t_from_ignition [s]'} strcat(nc,' [',uc,']') strcat(nb,' [',ub,']')]);
fid = fopen(fullfile(d,'events.csv'),'w');
fprintf(fid, 't_sim [s],t_from_ignition [s],event\n');
for i = 1:numel(R.events)
    fprintf(fid, '%.4f,%.4f,%s\n', R.events(i).t, R.events(i).t - R.t_ign, R.events(i).event);
end
fclose(fid);
M = R.summary; S = R.S;
fid = fopen(fullfile(d,'summary.txt'),'w');
fprintf(fid, 'DES-RDE testbed run: %s  (%s engine, %.1f s wall time)\n', S.name, R.engine, R.wall_time);
fprintf(fid, '%s\n', S.description);
fprintf(fid, 'Back pressure %.4g kPa | tanks CH4 %.2f MPa / O2 %.2f MPa | Cm %.2f / %.2f\n', ...
    P.pb/1e3, S.p_f0/1e6, S.p_o0/1e6, S.Cm_f, S.Cm_o);
fprintf(fid, 'Outcome: %s\n', local_outcome(M));
if M.ignited
    fprintf(fid, 'Burn %.2f s | mdot %.1f g/s | phi %.2f | pc %.3f MPa | F %.1f N | Isp %.1f s | impulse %.0f N s\n', ...
        M.burn_time, M.mdot_avg*1e3, M.phi_avg, M.pc_avg/1e6, M.F_avg, M.Isp_avg, M.impulse);
    fprintf(fid, 'Plenum fuel %.3f / ox %.3f MPa | detonation %.1f kHz avg | 3->2 wave switch at %.2f s\n', ...
        M.pple_f_avg/1e6, M.pple_o_avg/1e6, M.f_det_avg/1e3, M.t_wave_switch);
end
fprintf(fid, 'Propellant used: CH4 %.0f g, O2 %.0f g | flow start O2 %.2f s, CH4 %.2f s (rel. ignition)\n', ...
    M.m_f_used*1e3, M.m_o_used*1e3, M.t_ox_start, M.t_f_start);
if isfield(R, 'paper') && isfield(R.paper, 'Cm_f')
    Q = R.paper;
    fprintf(fid, 'Paper method (Eq. 1-2 on DAQ data): mdot %.1f g/s | phi %.2f | used CH4 %.0f g, O2 %.0f g | t_ope %.2f / %.2f s | Cm %.3f / %.3f\n', ...
        Q.mdot_avg*1e3, Q.phi_avg, Q.dm_f*1e3, Q.dm_o*1e3, Q.t_ope_f, Q.t_ope_o, Q.Cm_f, Q.Cm_o);
end
fprintf(fid, 'Peaks: pc %.3f MPa | wall TC chamber %.0f K, throat %.0f K\n', M.pc_peak/1e6, M.Tc_peak, M.Tth_peak);
if M.ignited
    b = R.comb(:,1) > 0.5; tb = R.t(b);
    kq = HF.t >= tb(1) + 0.3 & HF.t <= tb(end);
    fprintf(fid, 'Heat flux from TC data (Goto 2019 inverse): chamber %.2f, throat %.2f MW/m2 (burn mean) | plant %.2f / %.2f\n', ...
        mean(HF.q_c(kq))/1e6, mean(HF.q_th(kq))/1e6, mean(R.y(b,20))/1e6, mean(R.y(b,21))/1e6);
end
if isfield(R, 'flight') && ~isnan(R.flight.F_avg)
    FL = R.flight;
    fprintf(fid, 'Flight (IMU, Eq. 6): F %.0f N | F(pc) Eq. 7-8 %.0f N | Isp %.0f s | dv %.2f m/s | spin-up %.2f deg/s | torque %.2f N m\n', ...
        FL.F_avg, FL.Fpc_avg, FL.Isp_avg, FL.dv, FL.dwy_deg, FL.torque);
end
if isfield(R,'highrate_summary'), fprintf(fid, '%s\n', R.highrate_summary); end
fprintf(fid, 'Events (t from ignition A):\n');
for i = 1:numel(R.events)
    fprintf(fid, '  %8.3f s  %s\n', R.events(i).t - R.t_ign, R.events(i).event);
end
fclose(fid);
end

function s = local_outcome(M)
if M.abort_code > 0
    s = sprintf('ABORT code %d (%s)', M.abort_code, M.abort_text);
elseif M.ignited
    s = 'nominal run completed';
else
    s = 'no ignition';
end
end

function local_csv(f, A, hdr)
fid = fopen(f,'w');
fprintf(fid, '%s\n', strjoin(hdr, ','));
fclose(fid);
dlmwrite(f, A, '-append', 'precision', '%.6g'); %#ok<DLMWT>
end
