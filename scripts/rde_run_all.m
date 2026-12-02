function T = rde_run_all(varargin)
%RDE_RUN_ALL  Run every scenario and print a one-line result for each.
%   T = rde_run_all            (Simulink)      T = rde_run_all('engine','ref')
scen = {'ground','flight','coldflow','fault_nolight','fault_stuckA','fault_n2low', ...
        'fault_overpressure','fault_walltemp','fault_injector','fault_pcsensor', ...
        'ground_mcu','fault_estop','fault_ignopen','fault_ignopen_mcu'};
T = cell(numel(scen), 6);
for i = 1:numel(scen)
    plots = true;                     % every scenario gets its plots (fault runs show the abort)
    R = rde_run(scen{i}, 'plots', plots, 'quiet', true, varargin{:});
    M = R.summary;
    v = ''; if isfield(R,'validation') && ~isempty(R.validation), v = sprintf('%d/%d', sum([R.validation.pass]), numel(R.validation)); end
    T(i,:) = {scen{i}, M.abort_code, M.abort_text, M.burn_time, M.F_avg, v};
    fprintf('%-20s abort %d (%-32s) burn %5.2f s  F %6.1f N  validation %s\n', scen{i}, M.abort_code, M.abort_text, M.burn_time, M.F_avg, v);
end
end
