function R = rde_process(R, S, P, opt)
%RDE_PROCESS  Everything after the simulation: the paper's processing of the recorded data,
%   summary, validation, plots and files. Used by rde_run and by the operator console.
%   opt: outdir, plots, quiet, keep_raw, engine
if ~isfield(opt, 'engine'), opt.engine = 'simulink'; end
if ~isfield(opt, 'keep_raw'), opt.keep_raw = false; end
if ~isfield(opt, 'quiet'), opt.quiet = true; end
if ~isfield(opt, 'plots'), opt.plots = true; end
if ~isfield(R, 'wall_time'), R.wall_time = NaN; end
if ~exist(opt.outdir, 'dir'), mkdir(opt.outdir); end
Rraw = R;                                    % kept so a run can be re-processed without re-simulating
R.engine = opt.engine;
R.S = S;
R.t_ign = S.t_fire + S.seq.t_ignA;
R.events = rde_events(R);
R.summary = rde_summary(R, P);
R.paper = rde_paper_massflow(R, P);     % paper's Eq. 1-2 method on the DAQ channels
R.heat  = rde_inverse_heatflux(R, P);   % paper's inverse conduction on the recorded TC data
R.flight = rde_flight_perf(R, P);       % paper's IMU / Eq. 6-8 method (flight only)

% ---- save ----
R.outdir = opt.outdir;
H = rde_highrate(R, P, opt.outdir, opt.plots);
R.highrate_summary = H.summary;
R.highrate = rmfield(H, intersect(fieldnames(H), {'t','p_cf','a_c','rec','spec'}));
rde_save_run(R, P);
if any(strcmpi(S.name, {'ground','flight','ground_mcu'}))
    R.validation = rde_validate(R, P, opt.outdir);
end
if opt.plots
    rde_plot_run(R, P, opt.outdir);
    try
        R.props = rde_plot_props(R, P, opt.outdir);   % CoolProp / Cantera views (needs Python)
    catch err
        warning('rde_process:props', 'property plots skipped: %s', err.message);
    end
end
hr = R.hr; R.hr = struct('fs', hr.fs, 'note', 'series in highrate.mat');   % keep log.mat small
save(fullfile(opt.outdir, 'log.mat'), 'R', 'P', '-v7');
if opt.keep_raw
    save(fullfile(opt.outdir, 'raw.mat'), 'Rraw', '-v7.3');
end
R.hr = hr;
if ~opt.quiet
    fprintf('\n%s', fileread(fullfile(opt.outdir, 'summary.txt')));
    if isfield(R, 'validation')
        fprintf('%s', fileread(fullfile(opt.outdir, 'validation.txt')));
    end
    fprintf('Results: %s\n', opt.outdir);
end
end
