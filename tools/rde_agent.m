function rde_agent(action)
%RDE_AGENT  File-based command runner, so jobs can be sent to MATLAB without typing into the GUI.
%
%   rde_agent start    poll <testbed>/_agent/inbox once a second
%   rde_agent stop     stop polling
%   rde_agent status   show whether the runner is active
%
%   A job is a plain MATLAB script (.m, no local functions) placed in _agent/inbox. Jobs run one
%   at a time in name order, in the base workspace. All Command Window output of a job is written
%   to _agent/outbox/<job>.log, ending with a STATUS line (OK or ERROR with the full report).
%   The job file is then moved to _agent/done. Only files inside this testbed folder are read.
if nargin < 1, action = 'start'; end
ag = local_dirs();
switch lower(action)
    case 'start'
        local_stop();
        t = timer('Tag', 'rde_agent', 'ExecutionMode', 'fixedSpacing', 'Period', 1, ...
            'BusyMode', 'drop', 'TimerFcn', @(~,~) local_poll(ag), ...
            'ErrorFcn', @(~,e) fprintf(2, 'rde_agent timer error: %s\n', e.Data.message));
        start(t);
        fprintf('rde_agent running. Jobs: %s\n', fullfile(ag, 'inbox'));
    case 'stop'
        local_stop();
        fprintf('rde_agent stopped.\n');
    case 'status'
        t = timerfindall('Tag', 'rde_agent');
        if isempty(t), fprintf('rde_agent not running.\n');
        else, fprintf('rde_agent %s.\n', t(1).Running); end
    otherwise
        error('rde_agent:action', 'Unknown action "%s" (start, stop, status).', action);
end
end

function ag = local_dirs()
root = fileparts(fileparts(mfilename('fullpath')));
ag = fullfile(root, '_agent');
sub = {'inbox', 'outbox', 'done'};
for k = 1:numel(sub)
    d = fullfile(ag, sub{k});
    if ~exist(d, 'dir'), mkdir(d); end
end
end

function local_stop()
t = timerfindall('Tag', 'rde_agent');
if ~isempty(t), stop(t); delete(t); end
end

function local_poll(ag)
persistent busy lastbeat
if isempty(busy), busy = false; end
if isempty(lastbeat), lastbeat = 0; end
if now - lastbeat > 10/86400
    lastbeat = now;
    fid = fopen(fullfile(ag, 'heartbeat.txt'), 'w');
    if fid > 0, fprintf(fid, '%s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS')); fclose(fid); end
end
if busy, return; end
jobs = dir(fullfile(ag, 'inbox', '*.m'));
if isempty(jobs), return; end
[~, i] = sort({jobs.name}); jobs = jobs(i);
job = jobs(1);
busy = true;
src = fullfile(ag, 'inbox', job.name);
[~, name] = fileparts(job.name);
logf = fullfile(ag, 'outbox', [name '.log']);
code = fileread(src);
movefile(src, fullfile(ag, 'done', job.name), 'f');
if exist(logf, 'file'), delete(logf); end
diary(logf);
fprintf('### JOB %s started %s\n', name, datestr(now, 'yyyy-mm-dd HH:MM:SS'));
t0 = tic;
try
    evalin('base', code);
    status = 'OK';
catch ME
    fprintf(2, '%s\n', ME.getReport('extended', 'hyperlinks', 'off'));
    status = 'ERROR';
end
fprintf('### STATUS %s (%.1f s)\n', status, toc(t0));
diary off;
busy = false;
end
