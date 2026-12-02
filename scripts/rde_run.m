function R = rde_run(name, varargin)
%RDE_RUN  Run a testbed scenario, save the logs, plots and validation report.
%
%   R = rde_run('ground')                       Simulink model, default outputs
%   R = rde_run('flight')
%   R = rde_run('fault_nolight')                any scenario from rde_scenario
%   R = rde_run('interactive')                  real-time, drive it from the operator panel
%   R = rde_run('ground','engine','ref')        pure-MATLAB reference simulation (no Simulink)
%   R = rde_run('ground','plots',false)         skip figures
%   R = rde_run('ground','modify',@(S) setfield(S,'p_o0',10e6))   edit the scenario before running
%   R = rde_run('ground','keep_raw',true)       also save raw.mat (simulation output before processing)
%   R = rde_run('ground','raw',Rraw)            re-process a saved raw simulation without re-simulating
%
%   Outputs go to runs/<yyyymmdd_HHMMSS>_<scenario>/ :
%     log.mat           full log (R struct, without the 102.4 kHz series)
%     daq_lowrate.csv   the 14 low-speed channels at 819.2 Hz as received in the SMT stream
%     imu.csv           IMU words at their 10 Hz refresh (SMT stream)
%     physical.csv      plant truth (41 signals)
%     control.csv       valve / igniter commands, sequencer state, abort code
%     events.csv        sequencer state changes and abort
%     summary.txt       key results
%     highrate.mat      102.4 kHz p_cf,rde and a_c,rde from the in-model fast field (whole burn),
%                       spectra and the frequency track
%     pcm_rats_record.csv  0.7-1.2 s after ignition, the record the paper had
%     heatflux.csv      wall heat flux from the TC data by the paper's inverse method
%     validation.csv / validation.txt   comparison with the papers (ground, flight)
%     live/smt.csv|mat, live/pcm.csv|mat, live/fast_engineering.mat   streams recorded during the run
%     plots/*.png
opt = struct('engine','simulink','plots',true,'modify',[],'outdir','','quiet',false,'raw',[],'keep_raw',false);
for i = 1:2:numel(varargin), opt.(varargin{i}) = varargin{i+1}; end
if nargin < 1, name = 'ground'; end
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root); rde_setup(false);

S = rde_scenario(name);
if ~isempty(opt.modify), S = opt.modify(S); end
[~, P] = rde_model_vars(S);

stamp = datestr(now, 'yyyymmdd_HHMMSS'); %#ok<TNOW1,DATST>
if isempty(opt.outdir), opt.outdir = fullfile(root, 'runs', [stamp '_' S.name]); end
if ~exist(opt.outdir, 'dir'), mkdir(opt.outdir); end
tic;
if ~isempty(opt.raw), opt.engine = 'raw'; end
switch lower(opt.engine)
    case 'raw'
        R = opt.raw;
    case 'simulink'
        mdl = 'RDE_Testbed';
        if ~exist(fullfile(root,'model',[mdl '.slx']), 'file')
            build_rde_testbed('noopen');
        end
        load_system(fullfile(root,'model',[mdl '.slx']));
        if S.realtime
            % interactive operation now goes through the operator console (Phase 5)
            rde_console('ground'); R = []; return
        end
        rde_live_log('open', fullfile(opt.outdir, 'live'));   % SMT / PCM files grow during the run
        in = rde_sim_input(mdl, S);
        try, in = in.setModelParameter('EnablePacing', 'off'); catch, end
        out = sim(in);
        rde_live_log('close');
        if ~isempty(out.ErrorMessage), error('rde_run:sim', '%s', out.ErrorMessage); end
        R = rde_collect(out, P);
    case 'ref'
        R = rde_simulate_ref(S, P);
    otherwise
        error('engine must be ''simulink'' or ''ref''');
end
R.wall_time = toc;
R = rde_process(R, S, P, opt);
end
