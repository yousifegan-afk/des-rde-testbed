function out = rde_live_log(cmd, stream, t, data)
%RDE_LIVE_LOG  Live recording of the telemetry streams while the model runs (Phase 5).
%   Called every 819.2 Hz frame from the Telemeter_SMT and RATS_PCM blocks (extrinsic), so the
%   files grow during the run, the way the ground station and RATS recorded them:
%     smt.csv / smt.mat   SMT: 14 low-speed channels + IMU words + frame counter (every frame)
%     pcm.csv / pcm.mat   PCM / RATS: p_cf,rde and a_c,rde at 102.4 kHz, only inside the record
%                         window (0.7-1.2 s after ignition), as the paper had them
%     fast_engineering.mat  the same fast channels for the whole burn (beyond the paper)
%   CSV rows are flushed every 0.25 s of simulated time; the MAT copies are updated every 1 s.
%
%   rde_live_log('open', dir)          start a recording in dir (rde_run / rde_console do this)
%   rde_live_log('write', stream, t, data)
%   rde_live_log('close')              flush and close (model StopFcn)
%   L = rde_live_log('peek')           latest SMT rows for live displays (struct: t, smt)
%   rde_live_log('dir')                current recording folder
persistent S
out = [];
if isempty(S), S = local_empty(); end
switch cmd
    case 'open'
        local_close(S);
        S = local_open(local_empty(), stream);
    case 'write'
        if ~S.open
            % a run started from the editor without rde_run / the console: record anyway
            d = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'runs', 'live', ...
                [datestr(now, 'yyyymmdd_HHMMSS') '_editor']); %#ok<TNOW1,DATST>
            S = local_open(S, d);
        end
        data = data(:)';
        switch stream
            case 'smt'
                S.smt_buf(end+1, :) = [t data];
                if t - S.t_flush >= 0.25, S = local_flush(S, t); end
            case 'status'
                S.stat_buf(end+1, :) = [t data];
            case 'pcm'
                nf = (numel(data) - 2) / 2;
                S.rec = data(2*nf+1) > 0.5;
                p = data(1:nf); a = data(nf+1:2*nf); rec = data(2*nf+1);
                if any(p ~= 0)
                    tt = t - ((nf-1):-1:0)/102400;
                    S.fast_buf(end+1:end+nf, :) = [tt' p' a'];
                    if rec > 0.5, S.pcm_buf(end+1:end+nf, :) = [tt' p' a']; end
                end
        end
    case 'close'
        local_close(S);
        S.open = false;
    case 'peek'
        out.t = S.peek(:,1); out.smt = S.peek(:,2:end); out.dir = S.dir;
        out.status = S.peek_stat(:,2:end); out.rec = S.rec;
    case 'dir'
        out = S.dir;
    case 'state'
        out = S;
end
end

function S = local_open(S, d)
S.dir = d;
if ~exist(S.dir, 'dir'), mkdir(S.dir); end
[n1, u1] = rde_signal_names('smt');
S.fid_smt = fopen(fullfile(S.dir, 'smt.csv'), 'w');
fprintf(S.fid_smt, '%s\n', strjoin(['t_sim [s]', strcat(n1, ' [', u1, ']')], ','));
S.fid_pcm = fopen(fullfile(S.dir, 'pcm.csv'), 'w');
fprintf(S.fid_pcm, 't_sim [s],p_cf_rde [Pa],a_c_rde [G]\n');
S.fid_st = fopen(fullfile(S.dir, 'status.csv'), 'w');
fprintf(S.fid_st, ['t_sim [s],vcmd_RSa,vcmd_RSb,vcmd_F2a,vcmd_F2b,vcmd_O2a,vcmd_O2b,vcmd_NRF,ignA_fired,ignB_fired,' ...
    'state,abort,burn_window,act_power,arm_perm,trigger,shotA,shotB,cont_ok,estop,ign_mode,relay,ignA_req,ignB_req\n']);
S.open = true;
end

function S = local_empty()
S.open = false; S.dir = ''; S.fid_smt = -1; S.fid_pcm = -1;
S.smt_buf = zeros(0, 23); S.pcm_buf = zeros(0, 3); S.fast_buf = zeros(0, 3);
S.smt_all = zeros(0, 23); S.pcm_all = zeros(0, 3); S.fast_all = zeros(0, 3);
S.t_flush = 0; S.t_mat = 0; S.peek = zeros(0, 23);
S.stat_buf = zeros(0, 24); S.stat_all = zeros(0, 24); S.peek_stat = zeros(0, 24); S.rec = false; S.fid_st = -1;
end

function S = local_flush(S, t)
if S.fid_smt > 0 && ~isempty(S.smt_buf)
    fprintf(S.fid_smt, [repmat('%.7g,', 1, size(S.smt_buf,2)-1) '%.7g\n'], S.smt_buf');
end
if S.fid_pcm > 0 && ~isempty(S.pcm_buf)
    fprintf(S.fid_pcm, '%.9g,%.6g,%.5g\n', S.pcm_buf');
end
S.smt_all = [S.smt_all; S.smt_buf]; S.pcm_all = [S.pcm_all; S.pcm_buf]; S.fast_all = [S.fast_all; S.fast_buf];
if S.fid_st > 0 && ~isempty(S.stat_buf)
    fprintf(S.fid_st, [repmat('%.6g,', 1, 23) '%.6g\n'], S.stat_buf');
end
S.stat_all = [S.stat_all; S.stat_buf]; S.stat_buf = zeros(0, 24);
S.peek_stat = S.stat_all(max(1, end-8191):end, :);
S.peek = S.smt_all(max(1, end-8191):end, :);
S.smt_buf = zeros(0, 23); S.pcm_buf = zeros(0, 3); S.fast_buf = zeros(0, 3);
S.t_flush = t;
if t - S.t_mat >= 1.0
    local_mat(S); S.t_mat = t;
end
end

function local_mat(S)
if isempty(S.dir), return, end
[n1, u1] = rde_signal_names('smt'); %#ok<ASGLU>
smt = S.smt_all; smt_names = ['t_sim', n1]; smt_units = ['s', u1]; %#ok<NASGU>
save(fullfile(S.dir, 'smt.mat'), 'smt', 'smt_names', 'smt_units', '-v7');
pcm = S.pcm_all; pcm_names = {'t_sim','p_cf_rde','a_c_rde'}; pcm_units = {'s','Pa','G'}; %#ok<NASGU>
save(fullfile(S.dir, 'pcm.mat'), 'pcm', 'pcm_names', 'pcm_units', '-v7');
end

function local_close(S)
if ~S.open, return, end
S = local_flush(S, inf);
local_mat(S);
fast = S.fast_all; fast_names = {'t_sim','p_cf_rde','a_c_rde'}; %#ok<NASGU>
if ~isempty(S.dir), save(fullfile(S.dir, 'fast_engineering.mat'), 'fast', 'fast_names', '-v7'); end
if S.fid_smt > 0, fclose(S.fid_smt); end
if S.fid_pcm > 0, fclose(S.fid_pcm); end
if S.fid_st > 0, fclose(S.fid_st); end
status = S.stat_all; %#ok<NASGU>
if ~isempty(S.dir), save(fullfile(S.dir, 'status.mat'), 'status', '-v7'); end
end
