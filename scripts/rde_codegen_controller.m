function info = rde_codegen_controller(launchReport)
%RDE_CODEGEN_CONTROLLER  Generate embedded C for the MCU CPU (Stateflow sequencer + abort monitor)
%   with Embedded Coder, for a generic ARM Cortex-M, then compile the generated sources with the
%   host C compiler as a check (portable word sizes, so the 32-bit target types are kept).
%   The plant, instrumentation, FPGA acquisition, PDU and rocket system stay on the desktop.
%   Output: codegen/RDE_Testbed_..._ert_rtw (report: html/), codegen/compile_check.txt
%
%   info = rde_codegen_controller(false)   no report window; info.files, info.compiled, info.loc
if nargin < 1, launchReport = true; end
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root); rde_setup(false);
mdl = 'RDE_Testbed';
cpu = [mdl '/DES_Avionics/MCU/CPU'];
wasOpen = bdIsLoaded(mdl);
load_system(fullfile(root,'model',[mdl '.slx']));
cg = fullfile(root,'codegen'); if ~exist(cg,'dir'), mkdir(cg); end
old = Simulink.fileGenControl('getConfig');
Simulink.fileGenControl('set', 'CodeGenFolder', cg, 'CacheFolder', fullfile(cg,'cache'), 'createDir', true);
c = onCleanup(@() Simulink.fileGenControl('setConfig','config',old));
cs0 = getActiveConfigSet(mdl); cs1 = copy(cs0); cs1.Name = 'CodegenTmp';
attachConfigSet(mdl, cs1, true); setActiveConfigSet(mdl, cs1.Name);
restore = onCleanup(@() local_restore(mdl, cs0.Name, cs1.Name));
set_param(mdl, 'SystemTargetFile', 'ert.tlc');
set_param(mdl, 'ProdHWDeviceType', 'ARM Compatible->ARM Cortex-M');
try, set_param(mdl, 'PortableWordSizes', 'on'); catch, end
set_param(mdl, 'GenerateReport', 'on', 'LaunchReport', local_onoff(launchReport), 'GenCodeOnly', 'on');
try, set_param(mdl, 'GenerateComments', 'on', 'MATLABSourceComments', 'on'); catch, end
try, set_param(mdl, 'TargetLang', 'C'); catch, end
slbuild(cpu);
clear restore                         % back to the model's own configuration
if wasOpen, set_param(mdl, 'Dirty', 'off'); else, close_system(mdl, 0); end
% ---- compile check with the host compiler -----------------------------------------------
d = dir(fullfile(cg, '*_ert_rtw')); [~, i] = max([d.datenum]); src = fullfile(cg, d(i).name);
files = dir(fullfile(src, '*.c'));
info.dir = src; info.files = {files.name};
info.loc = 0;
for k = 1:numel(files), info.loc = info.loc + numel(splitlines(fileread(fullfile(src, files(k).name)))); end
inc = {src, fullfile(cg, 'slprj', 'ert', '_sharedutils'), fullfile(matlabroot,'extern','include'), ...
       fullfile(matlabroot,'simulink','include'), fullfile(matlabroot,'rtw','c','src')};
inc = inc(cellfun(@(d) exist(d, 'dir') == 7, inc));
gcc = local_gcc();
if ~isempty(gcc)   % MinGW's cc1 needs its own bin folder on the PATH, else gcc fails silently
    p0 = getenv('PATH'); setenv('PATH', [fileparts(gcc) ';' p0]); cleanup = onCleanup(@() setenv('PATH', p0));
end
log = {};
info.compiled = ~isempty(gcc);
for k = 1:numel(files)
    if isempty(gcc), break, end
    cmd = sprintf('"%s" -std=c99 -Wall -c "%s" -o "%s" %s', gcc, fullfile(src, files(k).name), ...
        fullfile(tempdir, [files(k).name '.o']), strjoin(strcat('-I"', inc, '"'), ' '));
    cmd = [cmd ' 2>&1'];
    [st, out] = system(cmd);
    log{end+1} = sprintf('%s: %s %s', files(k).name, local_ok(st), strtrim(out)); %#ok<AGROW>
    info.compiled = info.compiled && st == 0;
end
fid = fopen(fullfile(cg, 'compile_check.txt'), 'w');
fprintf(fid, 'Embedded Coder, ERT, ARM Cortex-M (portable word sizes), %s\nGenerated: %s (%d lines)\n', datestr(now), src, info.loc); %#ok<TNOW1,DATST>
if isempty(gcc), fprintf(fid, 'No host C compiler found (MinGW): compile check skipped.\n'); end
fprintf(fid, '%s\n', log{:});
fclose(fid);
fprintf('CPU C code: %s (%d files, %d lines); host compile %s\n', src, numel(files), info.loc, local_ok(~info.compiled));
end

function g = local_gcc()
g = '';
try
    cc = mex.getCompilerConfigurations('C', 'Selected');
    cand = fullfile(cc.Location, 'bin', 'gcc.exe');
    if exist(cand, 'file'), g = cand; end
catch
end
end

function s = local_ok(st)
if st == 0, s = 'OK'; else, s = 'FAILED'; end
end

function s = local_onoff(b)
if b, s = 'on'; else, s = 'off'; end
end

function local_restore(mdl, orig, tmp)
setActiveConfigSet(mdl, orig);
detachConfigSet(mdl, tmp);
end
