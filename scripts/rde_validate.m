function V = rde_validate(R, P, outdir)
%RDE_VALIDATE  Compare a ground or flight run with the published data.
%   Reference: Goto et al. 2023 (Fig. 9 digitised, Table 1, text values, Figs. 11-13).
%   Every model value here is worked out from the simulated records (SMT, PCM/RATS, IMU) by the
%   paper's own processing: Eqs. 1-2 mass flow, inverse conduction heat flux, PSD, Eq. 6 thrust.
%   Plant truth is never compared with a paper value.
%   Tolerances are the paper's stated uncertainties where given, otherwise digitising accuracy.
tr = R.t - R.t_ign; M = R.summary;
% quantities read off the recorded channels (not plant truth)
bm = R.comb(:,1) > 0.5 & R.meas(:,8) > P.lim.pc_light;
pc_meas = mean(R.meas(bm, 8));
t_ox0 = tr(find(R.meas(:,7) > 0.2e6, 1)); t_f0 = tr(find(R.meas(:,6) > 0.2e6, 1));
if isempty(t_ox0), t_ox0 = NaN; end
if isempty(t_f0), t_f0 = NaN; end
rows = {};
switch R.S.name
    case {'ground','ground_mcu'}
        D = rde_reference('ground'); td = D.t_from_ignition_s;
        rows(end+1,:) = rmsrow('p_t,o line pressure RMS error (-1..6 s)', tr, R.meas(:,2)/1e6, td, D.pt_o, [-1 6], 0.30, 'MPa', 'Fig. 9b');
        rows(end+1,:) = rmsrow('p_t,f line pressure RMS error (-1..6 s)', tr, R.meas(:,1)/1e6, td, D.pt_f, [-1 6], 0.30, 'MPa', 'Fig. 9b');
        rows(end+1,:) = rmsrow('p_ple,o RMS error (burn)', tr, R.meas(:,7)/1e6, td, D.pple_o, [0.3 5.9], 0.02, 'MPa', 'Fig. 9b');
        rows(end+1,:) = rmsrow('p_ple,f1 RMS error (burn)', tr, R.meas(:,5)/1e6, td, D.pple_f1, [0.3 5.9], 0.02, 'MPa', 'Fig. 9b');
        rows(end+1,:) = rmsrow('p_ple,f2 RMS error (burn)', tr, R.meas(:,6)/1e6, td, D.pple_f2, [0.3 5.9], 0.02, 'MPa', 'Fig. 9b');
        rows(end+1,:) = rmsrow('p_c,rde RMS error (burn)', tr, R.meas(:,8)/1e6, td, D.pc, [0.3 5.9], 0.015, 'MPa', 'Fig. 9b');
        rows(end+1,:) = rmsrow('p_th,rde RMS error (burn)', tr, R.meas(:,9)/1e6, td, D.pth, [0.3 5.9], 0.015, 'MPa', 'Fig. 9b');
        Q = R.paper;   % mass flow worked out from the DAQ channels with the paper's Eqs. 1-2
        rows(end+1,:) = valrow('mean mass flow, Eq. 2 on DAQ data (burn)', Q.mdot_avg*1e3, 175, 11, 'g/s', 'text, +/-11');
        rows(end+1,:) = valrow('mean equivalence ratio, Eq. 2 (burn)', Q.phi_avg, 1.2, 0.2, '-', 'text, +/-0.2');
        rows(end+1,:) = rmsrow('total mass flow RMS error, Eq. 2 (burn)', tr, Q.mdot_t*1e3, td, D.mdot_t, [0.3 5.9], 11, 'g/s', 'Fig. 9b');
        rows(end+1,:) = rmsrow('O2 mass flow RMS error, Eq. 2 (burn)', tr, Q.mdot_o*1e3, td, D.mdot_ox, [0.3 5.9], 11, 'g/s', 'Fig. 9b');
        rows(end+1,:) = rmsrow('CH4 mass flow RMS error, Eq. 2 (burn)', tr, Q.mdot_f*1e3, td, D.mdot_f, [0.3 5.9], 5, 'g/s', 'Fig. 9b');
        rows(end+1,:) = valrow('mean chamber pressure p_c,rde record (burn)', pc_meas/1e6, 0.24, 0.02, 'MPa', 'Fig. 9b annotation');
        rows(end+1,:) = valrow('O2 used, Eq. 1 on DAQ data', Q.dm_o*1e3, 1120, 223, 'g', 'Table 1, +/-223');
        rows(end+1,:) = valrow('CH4 used, Eq. 1 on DAQ data', Q.dm_f*1e3, 306, 59, 'g', 'Table 1, +/-59');
        rows(end+1,:) = valrow('O2 valve-open duration t_ope', Q.t_ope_o, 7.67, 0.10, 's', 'Table 1');
        rows(end+1,:) = valrow('CH4 valve-open duration t_ope', Q.t_ope_f, 7.32, 0.10, 's', 'Table 1');
        rows(end+1,:) = valrow('O2 orifice factor Cm recovered by Eq. 1-2', Q.Cm_o, 0.82, 0.03, '-', 'Table 1');
        rows(end+1,:) = valrow('CH4 orifice factor Cm recovered by Eq. 1-2', Q.Cm_f, 0.92, 0.03, '-', 'Table 1');
        rows(end+1,:) = valrow('O2 flow start rel. ignition (p_ple,o > 0.2 MPa)', t_ox0, -1.54, 0.10, 's', 'Fig. 9b (digitised)');
        rows(end+1,:) = valrow('CH4 flow start rel. ignition (p_ple,f2 > 0.2 MPa)', t_f0, -1.12, 0.10, 's', 'Fig. 9b (digitised)');
        rows(end+1,:) = valrow('burn duration', M.burn_time, 6.06, 0.05, 's', 'Fig. 9b');
        rows(end+1,:) = valrow('3 -> 2 wave switch, from the p_cf frequency track', R.highrate.t_switch, 3.0, 0.7, 's', 'text "about 3 s" (camera), Fig. 10');
        W = rde_reference('ground_wallT'); [tw, Tcw, Tthw] = stairs_ref(W, 24.93);
        rows(end+1,:) = rmsrow('wall TC chamber RMS error vs stairs (0..9 s)', tr, R.meas(:,10), tw, Tcw, [0 9], 100, 'K', 'Fig. 9b stairs (read manually)');
        rows(end+1,:) = rmsrow('wall TC throat RMS error vs stairs (0..9 s)', tr, R.meas(:,11), tw, Tthw, [0 9], 100, 'K', 'Fig. 9b stairs (read manually)');
        % the paper's ground heat flux is a sawtooth (inverse conduction on stair-stepped TC data):
        % compare the tops of the teeth (the digitised mean is biased low by the 5-point median)
        Q = R.heat; tq = Q.t - R.t_ign; tops = [];
        for a0 = 1.5:0.5:5.5, k = tq >= a0 & tq < a0 + 0.5; tops(end+1) = max(Q.q_th(k)); end %#ok<AGROW>
        rows(end+1,:) = valrow('ground throat heat flux, sawtooth tops 1.5-6 s', mean(tops)/1e6, 4.6, 1.0, 'MW/m2', 'Fig. 9b (read by eye)');
        rows(end+1,:) = rippl(R, tr, 8, 6.5, 3.0, 'Fig. 9b, band width read by eye (~30 kPa peak-to-peak)');
        rows = [rows; hrrows(R)];
    case 'flight'
        D = rde_reference('flight'); td = D.t_from_ignition_s;
        FL = R.flight;
        rows(end+1,:) = valrow('mean thrust from IMU, Eq. 6, M dAy (burn)', FL.F_avg, 518, 52, 'N', 'text / Fig. 13 (tolerance 10 %)');
        rows(end+1,:) = valrow('mean thrust from p_c, Eqs. 7-8 (burn)', FL.Fpc_avg, 518, 52, 'N', 'Fig. 13 grey (agrees with IMU)');
        rows(end+1,:) = valrow('specific impulse, IMU thrust / Eq. 2 flow', FL.Isp_avg, 290, 18, 's', 'text, +/-18');
        rows(end+1,:) = valrow('velocity change from IMU', FL.dv, 8.0, 0.8, 'm/s', 'text (tolerance 10 %)');
        rows(end+1,:) = valrow('spin-up from IMU gyro', FL.dwy_deg, 5.7, 0.6, 'deg/s', 'text (tolerance 10 %)');
        rows(end+1,:) = valrow('mean roll torque Iy dw/t_burn', FL.torque, 0.26, 0.05, 'N m', 'text');
        rows(end+1,:) = valrow('cold-flow Isp before ignition, IMU / ideal Eq. 9-10', FL.Isp_cold_meas/FL.Isp_cold_ideal, 1.0, 0.1, '-', 'text: "matched well"');
        Q = R.paper;
        rows(end+1,:) = valrow('mean mass flow, Eq. 2 on DAQ data (burn)', Q.mdot_avg*1e3, 182, 11, 'g/s', 'text, +/-11');
        rows(end+1,:) = valrow('mean equivalence ratio, Eq. 2 (burn)', Q.phi_avg, 1.2, 0.2, '-', 'text, +/-0.2');
        rows(end+1,:) = valrow('O2 orifice factor Cm recovered by Eq. 1-2', Q.Cm_o, 0.75, 0.03, '-', 'Table 1 (flight)');
        rows(end+1,:) = valrow('CH4 orifice factor Cm recovered by Eq. 1-2', Q.Cm_f, 0.86, 0.03, '-', 'Table 1 (flight)');
        rows(end+1,:) = valrow('mean chamber pressure p_c,rde record (burn)', pc_meas/1e6, 0.26, 0.02, 'MPa', 'text');
        rows(end+1,:) = rmsrow('p_c,rde RMS error (burn)', tr, R.meas(:,8)/1e6, td, D.pc, [0.3 5.9], 0.03, 'MPa', 'Fig. 9a');
        W = rde_reference('flight_wallT');
        rows(end+1,:) = rmsrow('wall TC chamber RMS error (0..9.5 s)', tr, R.meas(:,10), W.t_from_ignition, W.Tc, [0 9.5], 100, 'K', 'Fig. 9a');
        rows(end+1,:) = rmsrow('wall TC throat RMS error (0..9.5 s)', tr, R.meas(:,11), W.t_from_ignition, W.Tth, [0 9.5], 100, 'K', 'Fig. 9a');
        Qh = R.heat; tq = Qh.t - R.t_ign;
        rows(end+1,:) = rmsrow('chamber heat flux from TC data, RMS error (0.5-5.9 s)', tq, Qh.q_c/1e6, td, D.qw_c, [0.5 5.9], 0.8, 'MW/m2', 'Fig. 9a');
        rows(end+1,:) = rmsrow('throat heat flux from TC data, RMS error (0.5-5.9 s)', tq, Qh.q_th/1e6, td, D.qw_th, [0.5 5.9], 0.8, 'MW/m2', 'Fig. 9a');
        rows = [rows; hrrows(R)];
        H = R.highrate;
        rows(end+1,:) = valrow('p_cf record mean, first 50 ms (AC coupling + thermal drift)', H.pcf_mean0/1e3, 75, 25, 'kPa', 'Fig. 11a by eye (fit target)');
        rows(end+1,:) = valrow('p_cf record mean, last 50 ms', H.pcf_mean1/1e3, -20, 25, 'kPa', 'Fig. 11a by eye (fit target)');
    otherwise
        V = []; return
end
V = cell2struct(rows, {'metric','model','reference','tolerance','unit','pass','source'}, 2);
npass = sum([V.pass]);
fid = fopen(fullfile(outdir,'validation.csv'),'w');
fprintf(fid, 'metric,model,reference,tolerance,unit,pass,source\n');
for i = 1:numel(V)
    fprintf(fid, '"%s",%.4g,%.4g,%.4g,%s,%d,"%s"\n', V(i).metric, V(i).model, V(i).reference, V(i).tolerance, V(i).unit, V(i).pass, V(i).source);
end
fclose(fid);
fid = fopen(fullfile(outdir,'validation.txt'),'w');
fprintf(fid, 'Validation against Goto et al. 2023 (%s): %d of %d checks within tolerance\n', R.S.name, npass, numel(V));
for i = 1:numel(V)
    s = 'PASS'; if ~V(i).pass, s = 'FAIL'; end
    fprintf(fid, '  %-4s %-46s model %9.4g  ref %9.4g  tol %7.3g %-4s [%s]\n', s, V(i).metric, V(i).model, V(i).reference, V(i).tolerance, V(i).unit, V(i).source);
end
fclose(fid);
end

function rows = hrrows(R)
% fast-stream checks (PCM/RATS record processed as in Sec. III.C)
H = R.highrate;
rows = {};
rows(end+1,:) = valrow('detonation frequency, record 0.7-1.2 s (PSD peak)', H.f_peak_window/1e3, 20.0, 0.5, 'kHz', 'Sec. III.C, Fig. 12');
rows(end+1,:) = valrow('second spectral peak (weaker pressure peak)', H.f2_window/1e3, 40.0, 2.0, 'kHz', 'Fig. 12');
rows(end+1,:) = valrow('a_c,rde peak in the 20 ms close-up', H.ac_peak_closeup, 400, 200, 'G', 'Fig. 11b (axis range)');
end

function r = rippl(R, tr, ch, ref, tol, src)
% ripple on a low-speed trace: rms about a 0.2 s moving mean, 1-5 s after ignition
k = tr >= 1 & tr <= 5;
x = R.meas(k, ch); n = max(1, round(0.2/median(diff(R.t))));
m = movmean(x, n);
r = {'p_c,rde trace ripple, rms about 0.2 s mean (1-5 s)', sqrt(mean((x - m).^2))/1e3, ref, tol, 'kPa', ...
     abs(sqrt(mean((x - m).^2))/1e3 - ref) <= tol, src};
end

function [t, a, b] = stairs_ref(W, X_ign)
% expand manually read stairs (X_start, X_end, value) onto a 0.05 s grid, time from ignition
t = []; a = []; b = [];
for i = 1:numel(W.X_start)
    tt = (W.X_start(i):0.05:W.X_end(i) - 1e-9)' - X_ign;
    t = [t; tt]; a = [a; W.Tc(i)*ones(size(tt))]; b = [b; W.Tth(i)*ones(size(tt))]; %#ok<AGROW>
end
end

function r = valrow(name, model, ref, tol, unit, src)
r = {name, model, ref, tol, unit, abs(model - ref) <= tol, src};
end

function r = rmsrow(name, tm, ym, tr, yr, win, tol, unit, src)
k = tr >= win(1) & tr <= win(2) & ~isnan(yr);
yi = interp1(tm, ym, tr(k), 'linear', NaN);
v = yi - yr(k); v = v(~isnan(v)); e = sqrt(mean(v.^2));
r = {name, e, 0, tol, unit, e <= tol, src};
end
