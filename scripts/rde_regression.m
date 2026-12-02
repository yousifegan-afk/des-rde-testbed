function [ok, report] = rde_regression(action, R)
%RDE_REGRESSION  Key results of a run against a stored baseline (Phase 5 regression check).
%   rde_regression('save', R)         store R's key numbers as the baseline for its scenario
%   [ok, rep] = rde_regression('check', R)   compare; ok = all within tolerance (true if no baseline)
%   Baselines: tests/baseline/<scenario>.mat. A change of model behaviour then shows up as a named
%   number that moved, not only as a validation row that flipped.
root = fileparts(fileparts(mfilename('fullpath')));
bdir = fullfile(root, 'tests', 'baseline'); if ~exist(bdir, 'dir'), mkdir(bdir); end
f = fullfile(bdir, [R.S.name '.mat']);
K = local_keys(R);
switch action
    case 'save'
        B = K; save(f, 'B'); ok = true; report = sprintf('baseline saved: %s', f);
    case 'check'
        ok = true; report = {};
        if ~exist(f, 'file'), report = 'no baseline'; return, end
        L = load(f); B = L.B;
        fn = fieldnames(B);
        for i = 1:numel(fn)
            b = B.(fn{i}); k = K.(fn{i});
            tol = max(abs(b.v) * b.rel, b.abs);
            pass = abs(k.v - b.v) <= tol || (isnan(k.v) && isnan(b.v));
            ok = ok && pass;
            report{end+1} = sprintf('%-4s %-28s %10.4g  baseline %10.4g  tol %.3g', local_pf(pass), fn{i}, k.v, b.v, tol); %#ok<AGROW>
        end
        report = strjoin(report, newline);
end
end

function K = local_keys(R)
M = R.summary; Q = R.paper;
K.abort_code = local_k(M.abort_code, 0, 0.5);
K.burn_time  = local_k(M.burn_time, 0, 0.02);
K.pc_meas    = local_k(mean(R.meas(R.comb(:,1) > 0.5, 8)), 0.01, 0);
K.mdot_eq2   = local_k(Q.mdot_avg, 0.01, 0);
K.phi_eq2    = local_k(Q.phi_avg, 0.01, 0);
K.Cm_f       = local_k(Q.Cm_f, 0.005, 0);
K.Cm_o       = local_k(Q.Cm_o, 0.005, 0);
K.Tc_peak    = local_k(M.Tc_peak, 0.01, 0);
if isfield(R, 'highrate'), K.f_peak = local_k(R.highrate.f_peak_window, 0.01, 0); end
if isfield(R, 'flight') && ~isnan(R.flight.F_avg)
    K.F_imu = local_k(R.flight.F_avg, 0.01, 0); K.Isp_imu = local_k(R.flight.Isp_avg, 0.01, 0);
end
if isfield(R, 'validation') && ~isempty(R.validation)
    K.validation_pass = local_k(sum([R.validation.pass]), 0, 0.5);
end
end

function k = local_k(v, rel, ab)
k = struct('v', double(v), 'rel', rel, 'abs', ab);
end

function s = local_pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
