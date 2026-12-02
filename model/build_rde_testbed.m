function mdl = build_rde_testbed(varargin)
%BUILD_RDE_TESTBED  Generate RDE_Testbed.slx programmatically.
%
%   build_rde_testbed            builds model/RDE_Testbed.slx (overwrites) and opens it
%   build_rde_testbed('noopen')  builds without opening a window
%
%   Top level drawn as Kawasaki 2022 Fig. 4 / Goto 2023 Fig. 4 (Phase 4):
%     Operator       GSE: scripted command table + operator panel; arm key, FIRE, ABORT, MANUAL,
%                    emergency stop, ignition authority switch (0 paper / 1 MCU)
%     RocketSystem   S-520 common instruments (ground: GSE): Timer (arming permission, trigger,
%                    igniter shots) and PyroPowerSupply
%     DES_Avionics   MCU = CPU (Stateflow Sequencer + AbortMonitor; atomic, 819.2 Hz, the
%                    code-generation target) + FPGA (sample/hold, ADC, SMT/PCM framing);
%                    CmdLatency (driver latency); PDU (actuator relay, valve drivers, igniter
%                    firing path, continuity check, emergency stop)
%     FeedSystem     Kawasaki Fig. 9 RDE branch (tanks, valves, orifices, N2 actuation)
%     RDE            chamber, plenums, nozzle, walls, combustion logic
%     Instrumentation sensors on the engine and lines: FastField > Ports > Transducers > AntiAlias; IMU
%     Vehicle        free-flying payload (flight) or test stand (ground)
%     Telemeter_SMT, RATS_PCM   the two recorded data streams (To Workspace)
%     Faults, test logging (plant truth, avionics signals)

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root); rde_setup(false);
mdl = 'RDE_Testbed';
if bdIsLoaded(mdl), close_system(mdl, 0); end
slx = fullfile(root, 'model', [mdl '.slx']);
if exist(slx, 'file'), delete(slx); end

S = rde_scenario('ground');
[~, P] = rde_model_vars(S);

new_system(mdl);
rde_model_data(mdl, S);          % model workspace holds all data; literal StopTime / FixedStep
% path setup on load and before every run, so the model works when opened on its own
pathcb = ['rde_root_ = fileparts(fileparts(get_param(bdroot,''FileName''))); ' ...
          'addpath(rde_root_); rde_setup(false); clear rde_root_'];
set_param(mdl, 'PostLoadFcn', pathcb, 'InitFcn', pathcb);
set_param(mdl, 'StopFcn', 'try, rde_live_log(''close''); catch, end');
set_param(mdl, 'Solver', 'ode3', 'SolverType', 'Fixed-step', 'ReturnWorkspaceOutputs', 'on', 'SaveTime', 'off', 'SaveOutput', 'off', ...
    'SaveState', 'off', 'SignalLogging', 'on', 'SignalLoggingName', 'logsout', 'AlgebraicLoopMsg', 'error');
try, set_param(mdl, 'SampleTimeColors', 'on'); catch, end

%% ---------------- Operator (GSE) -----------------------------------------------------
% op = [arm fire abort manual man_cmd(7) estop ign_mode]
op = [mdl '/Operator'];
add_block('built-in/Subsystem', op, 'Position', [40 60 180 180]);
local_mask(op, 'Operator / GSE\narm key, FIRE, ABORT,\nE-stop, ignition mode');
add_block('simulink/Sources/From Workspace', [op '/ScriptedCommands'], 'VariableName', 'OP_CMD', ...
    'SampleTime', 'Ts_ctrl', 'Interpolate', 'off', 'OutputAfterFinalValue', 'Holding final value', ...
    'Position', [40 40 160 70]);
names = {'OP_ARM','OP_FIRE','OP_ABORT','OP_MANUAL','OP_MANCMD','OP_ESTOP'};
vals = {'0','0','0','0','OP_MANCMD','0'};   % literal values so the dashboard controls can bind to them
for i = 1:numel(names)
    add_block('simulink/Sources/Constant', [op '/' names{i}], 'Value', vals{i}, ...
        'SampleTime', 'Ts_ctrl', 'Position', [40 100+50*i 130 125+50*i]);
end
add_block('simulink/Signal Routing/Mux', [op '/PanelMux'], 'Inputs', '[1 1 1 1 7 1]', 'Position', [200 150 205 440]);
for i = 1:numel(names), add_line(op, [names{i} '/1'], sprintf('PanelMux/%d', i)); end
add_block('simulink/Math Operations/MinMax', [op '/Combine'], 'Function', 'max', 'Inputs', '2', ...
    'Position', [260 60 300 110]);
add_line(op, 'ScriptedCommands/1', 'Combine/1');
add_line(op, 'PanelMux/1', 'Combine/2');
% ignition authority: scenario variable IGN_MODE, or the dashboard switch (literal, bindable)
add_block('simulink/Sources/Constant', [op '/IGN_MODE_SCN'], 'Value', 'IGN_MODE', 'SampleTime', 'Ts_ctrl', ...
    'Position', [200 470 270 500]);
add_block('simulink/Sources/Constant', [op '/OP_IGNMODE'], 'Value', '0', 'SampleTime', 'Ts_ctrl', ...
    'Position', [200 520 270 550]);
add_block('simulink/Math Operations/MinMax', [op '/IgnAuthority'], 'Function', 'max', 'Inputs', '2', ...
    'Position', [300 480 340 540]);
add_line(op, 'IGN_MODE_SCN/1', 'IgnAuthority/1'); add_line(op, 'OP_IGNMODE/1', 'IgnAuthority/2');
add_block('simulink/Signal Routing/Mux', [op '/OpMux'], 'Inputs', '[12 1]', 'Position', [370 60 375 200]);
add_line(op, 'Combine/1', 'OpMux/1'); add_line(op, 'IgnAuthority/1', 'OpMux/2');
add_block('built-in/Outport', [op '/op'], 'Position', [420 120 440 140]);
add_line(op, 'OpMux/1', 'op/1');

%% ---------------- Rocket system: timer + pyro power supply --------------------------
rs = [mdl '/RocketSystem'];
add_block('built-in/Subsystem', rs, 'Position', [40 240 180 340]);
local_mask(rs, 'Rocket system (S-520)\ntimer, pyro power supply\n(ground: GSE)');
add_block('built-in/Inport', [rs '/op'], 'Position', [20 50 40 70]);
add_block('simulink/Sources/Clock', [rs '/Clock'], 'Position', [20 110 40 130]);
add_block('simulink/User-Defined Functions/MATLAB Function', [rs '/Timer'], 'Position', [100 30 260 150]);
local_set_mfb([rs '/Timer'], sprintf([ ...
    'function tm = Timer(op, t, P)\n' ...
    '%%TIMER  Arming permission, MCU trigger and the two igniter shots (fcn/rde_timer_step.m).\n' ...
    '%%   tm = [arm_permission trigger shotA shotB]\n' ...
    'persistent st\n' ...
    'if isempty(st), st = struct(''t_trig'', -1); end\n' ...
    '[tm, st] = rde_timer_step(op, t, st, P);\n']), {'P'}, 'Ts_ctrl', {'tm','4'});
add_block('simulink/User-Defined Functions/MATLAB Function', [rs '/PyroPowerSupply'], 'Position', [320 30 460 150]);
local_set_mfb([rs '/PyroPowerSupply'], sprintf([ ...
    'function tm_out = PyroPowerSupply(tm)\n' ...
    '%%PYROPOWERSUPPLY  Ignition power to the RDE pyro igniters only with the arming permission.\n' ...
    'tm_out = [tm(1); tm(2); tm(3)*tm(1); tm(4)*tm(1)];\n']), {}, '', {'tm_out','4'});
add_block('built-in/Outport', [rs '/tm'], 'Position', [520 80 540 100]);
add_line(rs, 'op/1', 'Timer/1'); add_line(rs, 'Clock/1', 'Timer/2');
add_line(rs, 'Timer/1', 'PyroPowerSupply/1'); add_line(rs, 'PyroPowerSupply/1', 'tm/1');

%% ---------------- Faults ---------------------------------------------------------------
fl = [mdl '/Faults'];
add_block('built-in/Subsystem', fl, 'Position', [40 420 180 470]);
add_block('simulink/Sources/Clock', [fl '/Clock'], 'Position', [20 30 40 50]);
add_block('simulink/User-Defined Functions/MATLAB Function', [fl '/FaultGate'], 'Position', [90 20 200 60]);
local_set_mfb([fl '/FaultGate'], sprintf([ ...
    'function fa = FaultGate(t, FLT)\n' ...
    '%%FAULTGATE  1 once the scenario fault is active.\n' ...
    'fa = double(FLT.enabled > 0.5 && t >= FLT.t_fault);\n']), {'FLT'}, '', {'fa','1'});
add_line(fl, 'Clock/1', 'FaultGate/1');
add_block('built-in/Outport', [fl '/fa'], 'Position', [240 30 260 50]);
add_line(fl, 'FaultGate/1', 'fa/1');

%% ---------------- DES avionics: MCU (CPU + FPGA), PDU ---------------------------------
av = [mdl '/DES_Avionics'];
add_block('built-in/Subsystem', av, 'Position', [260 60 420 340]);
local_mask(av, 'DES avionics\nMCU (CPU + FPGA)\nPDU');
ains = {'op','tm','w','pcf_w','acc_w','imu','fa'};
for i = 1:numel(ains)
    add_block('built-in/Inport', [av '/' ains{i}], 'Position', [20 40+60*(i-1) 40 60+60*(i-1)]);
end
mc = [av '/MCU'];
add_block('built-in/Subsystem', mc, 'Position', [140 40 300 380]);
local_mask(mc, 'MCU\nCPU: sequencer, abort monitor\nFPGA: acquisition, telemetry');
mins = {'op','cont_ok','w','pcf_w','acc_w','imu','drv'};
for i = 1:numel(mins)
    add_block('built-in/Inport', [mc '/' mins{i}], 'Position', [20 40+60*(i-1) 40 60+60*(i-1)]);
end
local_build_cpu([mc '/CPU'], [160 30 320 200]);
rde_build_daq(mdl, [700 380 860 500], mc, [160 260 320 440], P);
mouts = {'ctrl','smt','pcm'};
for i = 1:3
    add_block('built-in/Outport', [mc '/' mouts{i}], 'Position', [420 60+80*(i-1) 440 80+80*(i-1)]);
end
L = {'op/1','CPU/1'; 'cont_ok/1','CPU/3'; 'FPGA/1','CPU/2'; ...
     'w/1','FPGA/1'; 'pcf_w/1','FPGA/2'; 'acc_w/1','FPGA/3'; 'imu/1','FPGA/4'; 'drv/1','FPGA/5'; ...
     'CPU/1','ctrl/1'; 'FPGA/2','smt/1'; 'FPGA/3','pcm/1'};
for i = 1:size(L,1), add_line(mc, L{i,1}, L{i,2}, 'autorouting', 'smart'); end
add_block('simulink/Discrete/Unit Delay', [av '/CmdLatency'], 'SampleTime', 'Ts_ctrl', ...
    'InitialCondition', 'zeros(13,1)', 'Position', [360 60 395 90]);
add_block('simulink/User-Defined Functions/MATLAB Function', [av '/PDU'], 'Position', [450 40 610 220]);
local_set_mfb([av '/PDU'], sprintf([ ...
    'function [drv, avx, cont_ok] = PDU(ctrl, tm, op, fa, P, FLT)\n' ...
    '%%PDU  Actuator power relay, valve drivers, igniter firing path, continuity check,\n' ...
    '%%   emergency stop (fcn/rde_pdu_step.m).\n' ...
    '[drv, avx, cont_ok] = rde_pdu_step(ctrl, tm, op, fa, P, FLT);\n']), {'P','FLT'}, 'Ts_ctrl', ...
    {'drv','13'; 'avx','10'; 'cont_ok','1'});
add_block('simulink/Discrete/Unit Delay', [av '/ContDelay'], 'SampleTime', 'Ts_ctrl', ...
    'InitialCondition', '1', 'Position', [650 250 685 280]);
aouts = {'drv','smt','pcm','avx','cpu'};
for i = 1:numel(aouts)
    add_block('built-in/Outport', [av '/' aouts{i}], 'Position', [720 60+60*(i-1) 740 80+60*(i-1)]);
end
L = {'op/1','MCU/1'; 'ContDelay/1','MCU/2'; 'w/1','MCU/3'; 'pcf_w/1','MCU/4'; 'acc_w/1','MCU/5'; 'imu/1','MCU/6'; ...
     'PDU/1','MCU/7'; 'MCU/1','CmdLatency/1'; 'CmdLatency/1','PDU/1'; 'tm/1','PDU/2'; 'op/1','PDU/3'; 'fa/1','PDU/4'; ...
     'PDU/3','ContDelay/1'; 'PDU/1','drv/1'; 'MCU/2','smt/1'; 'MCU/3','pcm/1'; 'PDU/2','avx/1'; 'MCU/1','cpu/1'};
for i = 1:size(L,1), add_line(av, L{i,1}, L{i,2}, 'autorouting', 'smart'); end

%% ---------------- Feed system (Kawasaki Fig. 9) and RDE -------------------------------
rde_build_feed(mdl, [520 40 680 170]);
rde_build_engine(mdl, [720 40 880 170], P);

%% ---------------- vehicle ---------------------------------------------------------------
vh = [mdl '/Vehicle'];
add_block('built-in/Subsystem', vh, 'Position', [940 220 1080 280]);
add_block('built-in/Inport', [vh '/y'],    'Position', [20 40 40 60]);
add_block('built-in/Inport', [vh '/comb'], 'Position', [20 100 40 120]);
add_block('simulink/User-Defined Functions/MATLAB Function', [vh '/Dynamics'], 'Position', [100 30 260 130]);
local_set_mfb([vh '/Dynamics'], sprintf([ ...
    'function veh = Dynamics(y, comb, P)\n' ...
    '%%DYNAMICS  Free-flying payload (flight) or test stand (ground) (fcn/rde_vehicle_step.m).\n' ...
    'persistent st\n' ...
    'if isempty(st), st = rde_vehicle_init(P); end\n' ...
    '[veh, st] = rde_vehicle_step(y, comb, st, P);\n']), {'P'}, 'Ts_daq', {'veh','[13 1]'});
add_block('built-in/Outport', [vh '/veh'], 'Position', [320 70 340 90]);
add_line(vh, 'y/1', 'Dynamics/1'); add_line(vh, 'comb/1', 'Dynamics/2'); add_line(vh, 'Dynamics/1', 'veh/1');

%% ---------------- top-level wiring --------------------------------------------------------
W = {'Operator/1','RocketSystem/1'; 'Operator/1','DES_Avionics/1'; 'RocketSystem/1','DES_Avionics/2'; ...
     'Instrumentation/1','DES_Avionics/3'; 'Instrumentation/2','DES_Avionics/4'; 'Instrumentation/3','DES_Avionics/5'; ...
     'Instrumentation/4','DES_Avionics/6'; 'Faults/1','DES_Avionics/7'; ...
     'DES_Avionics/1','FeedSystem/1'; 'DES_Avionics/1','RDE/2'; ...
     'Faults/1','FeedSystem/2'; 'Faults/1','RDE/3'; 'FeedSystem/1','RDE/1'; 'FeedSystem/2','RDE/4'; ...
     'RDE/1','Instrumentation/1'; 'RDE/2','Instrumentation/2'; 'Faults/1','Instrumentation/3'; 'Vehicle/1','Instrumentation/4'; ...
     'RDE/1','Vehicle/1'; 'RDE/2','Vehicle/2'};
for i = 1:size(W,1), add_line(mdl, W{i,1}, W{i,2}, 'autorouting', 'smart'); end

%% ---------------- recorded streams: telemeter (SMT) and RATS (PCM) ------------------------
local_stream(mdl, 'Telemeter_SMT', 'meas_log', 'DES_Avionics/2', [1160 380 1300 440], ...
    'Telemeter (SMT)\nlow-speed channels + IMU');
local_stream(mdl, 'RATS_PCM', 'pcm_log', 'DES_Avionics/3', [1160 470 1300 530], ...
    'RATS / telemeter (PCM)\np_cf, a_c at 102.4 kHz');
% housekeeping status words (PDU outputs + timer/PDU signals) go down the SMT link as well
sm = [mdl '/Telemeter_SMT'];
add_block('built-in/Inport', [sm '/status'], 'Position', [20 410 40 430]);
add_block('simulink/Sources/Clock', [sm '/Clock2'], 'Position', [20 470 40 490]);
add_block('simulink/User-Defined Functions/MATLAB Function', [sm '/LiveStatus'], 'Position', [140 420 220 480]);
rde_set_mfb([sm '/LiveStatus'], sprintf([ ...
    'function LiveStatus(x, t)\n' ...
    '%%LIVESTATUS  Append the avionics status words of this frame to status.csv (scripts/rde_live_log.m).\n' ...
    'coder.extrinsic(''rde_live_log'');\n' ...
    'rde_live_log(''write'', ''status'', t, x);\n']), {}, 'Ts_daq', cell(0,2));
add_line(sm, 'status/1', 'LiveStatus/1'); add_line(sm, 'Clock2/1', 'LiveStatus/2');
add_block('simulink/Signal Routing/Mux', [mdl '/statusMux'], 'Inputs', '[13 10]', 'Position', [1110 400 1115 450]);
add_line(mdl, 'DES_Avionics/1', 'statusMux/1', 'autorouting', 'smart');
add_line(mdl, 'DES_Avionics/4', 'statusMux/2', 'autorouting', 'smart');
add_line(mdl, 'statusMux/1', 'Telemeter_SMT/2', 'autorouting', 'smart');
% live view of the SMT stream
% channel selectors for the quick-look scopes on the top level (local_quicklook)
add_block('simulink/Signal Routing/Selector', [sm '/pSel'], 'InputPortWidth', '22', 'Indices', '[5 6 7 8 9]', 'Position', [320 250 350 280]);
add_block('simulink/Signal Routing/Selector', [sm '/tSel'], 'InputPortWidth', '22', 'Indices', '[10 11]', 'Position', [320 340 350 370]);
add_line(sm, 'smt/1', 'pSel/1', 'autorouting', 'smart'); add_line(sm, 'smt/1', 'tSel/1', 'autorouting', 'smart');

%% ---------------- test logging (plant truth, avionics) ------------------------------------
logs = {'y_log','RDE/1',[1160 40 1240 70]; 'comb_log','RDE/2',[1160 100 1240 130]; ...
        'ctrl_log','DES_Avionics/1',[1160 160 1240 190]; 'avx_log','DES_Avionics/4',[1160 220 1240 250]; ...
        'cpu_log','DES_Avionics/5',[1160 280 1240 310]; 'veh_log','Vehicle/1',[1160 340 1240 370]};
for i = 1:size(logs,1)
    b = [mdl '/' logs{i,1}];
    add_block('simulink/Sinks/To Workspace', b, 'VariableName', logs{i,1}, 'SaveFormat', 'Structure With Time', ...
        'SampleTime', 'Ts_daq', 'MaxDataPoints', 'inf', 'Position', logs{i,3});
    add_line(mdl, logs{i,2}, [logs{i,1} '/1'], 'autorouting', 'smart');
end

%% ---------------- displays ------------------------------------------------------------------
add_block('simulink/Signal Routing/Selector', [mdl '/stateSel'], 'InputPortWidth', '13', 'Indices', '[10 11]', 'Position', [960 560 990 590]);
add_line(mdl, 'DES_Avionics/1', 'stateSel/1', 'autorouting', 'smart');
add_block('simulink/Signal Routing/Demux', [mdl '/stateDemux'], 'Outputs', '2', 'Position', [1010 555 1015 595]);
add_line(mdl, 'stateSel/1', 'stateDemux/1');
add_block('simulink/Sinks/Display', [mdl '/SequencerState'], 'Position', [1040 550 1110 575]);
add_block('simulink/Sinks/Display', [mdl '/AbortCode'],      'Position', [1040 600 1110 625]);
add_line(mdl, 'stateDemux/1', 'SequencerState/1'); add_line(mdl, 'stateDemux/2', 'AbortCode/1');

%% ---------------- operator panel (Simulink Dashboard) -----------------------------------
local_dashboard(mdl);
local_quicklook(mdl);

%% ---------------- annotation ----------------------------------------------------------------
note = sprintf(['DES-RDE testbed (S-520-31 detonation engine system, Goto et al. 2023; Kawasaki et al. 2022)\n' ...
    'Run:  rde_run(''ground'')   |   console: rde_console   |   interactive: rde_run(''interactive'')\n' ...
    'Sequencer states: 0 SAFE 1 MANUAL 2 ARMED 3 PRECHARGE 4 OX_OPEN 5 FUEL_OPEN 6 IGN_A 7 BURN 8 SHUTDOWN 9 ABORT 10 VENT 11 COMPLETE\n' ...
    'Abort codes: 1 no light/flame-out 2 overpressure 3 backflow margin 4 wall temp 5 actuation pressure 6 pc sensor 7 operator 8 disarmed 9 E-stop 10 igniter continuity\n' ...
    'Ignition authority (IGN_MODE): 0 rocket timer fires the igniters (paper)  1 MCU fires them via the PDU (arm key, continuity check, E-stop)']);
try
    a = Simulink.Annotation([mdl '/note']); a.Text = note; a.Position = [40 640 1000 710];
catch
    % annotation is cosmetic only
end

save_system(mdl, slx);
if ~(nargin > 0 && strcmpi(varargin{1}, 'noopen')), open_system(mdl); end
fprintf('Built %s\n', slx);
end

%% ===========================================================================================
function local_set_mfb(blk, code, params, ts, outsizes)
rde_set_mfb(blk, code, params, ts, outsizes);
end

function local_mask(b, label)
m = Simulink.Mask.create(b);
m.Display = sprintf('disp(''%s'')', label);
end

function local_stream(mdl, name, var, src, pos, label)
b = [mdl '/' name];
add_block('built-in/Subsystem', b, 'Position', pos);
local_mask(b, label);
in = 'smt'; if strcmp(var, 'pcm_log'), in = 'pcm'; end
add_block('built-in/Inport', [b '/' in], 'Position', [20 50 40 70]);
add_block('simulink/Sinks/To Workspace', [b '/' var], 'VariableName', var, 'SaveFormat', 'Structure With Time', ...
    'SampleTime', 'Ts_daq', 'MaxDataPoints', 'inf', 'Position', [140 40 220 70]);
add_line(b, [in '/1'], [var '/1']);
% live recording to CSV / MAT while the model runs (scripts/rde_live_log.m, extrinsic)
add_block('simulink/Sources/Clock', [b '/Clock'], 'Position', [20 120 40 140]);
lv = [b '/LiveLog'];
add_block('simulink/User-Defined Functions/MATLAB Function', lv, 'Position', [140 100 220 150]);
rde_set_mfb(lv, sprintf([ ...
    'function LiveLog(x, t)\n' ...
    '%%LIVELOG  Append this frame to the live %s files of the run (scripts/rde_live_log.m).\n' ...
    'coder.extrinsic(''rde_live_log'');\n' ...
    'rde_live_log(''write'', ''%s'', t, x);\n'], upper(in), in), {}, 'Ts_daq', cell(0,2));
add_line(b, [in '/1'], 'LiveLog/1'); add_line(b, 'Clock/1', 'LiveLog/2');
add_line(mdl, src, [name '/1'], 'autorouting', 'smart');
end

function local_build_cpu(ct, pos)
% CPU of the MCU: Stateflow sequencer + abort monitor (atomic, the code-generation target)
add_block('built-in/Subsystem', ct, 'Position', pos, 'TreatAsAtomicUnit', 'on');
add_block('built-in/Inport', [ct '/op'],      'Position', [20 60 40 80]);
add_block('built-in/Inport', [ct '/meas'],    'Position', [20 300 40 320]);
add_block('built-in/Inport', [ct '/cont_ok'], 'Position', [20 420 40 440]);
add_block('simulink/Signal Routing/Demux', [ct '/opDemux'],   'Outputs', '[1 1 1 1 7 1 1]', 'Position', [80 20 85 220]);
add_block('simulink/Signal Routing/Demux', [ct '/measDemux'], 'Outputs', '[7 1 3 1 2]', 'Position', [80 260 85 380]);
add_line(ct, 'op/1', 'opDemux/1');
add_line(ct, 'meas/1', 'measDemux/1');
add_block('simulink/Sinks/Terminator', [ct '/t1'], 'Position', [120 255 130 265]);
add_block('simulink/Sinks/Terminator', [ct '/t3'], 'Position', [120 320 130 330]);
add_block('simulink/Sinks/Terminator', [ct '/t5'], 'Position', [120 360 130 370]);
add_line(ct, 'measDemux/1', 't1/1'); add_line(ct, 'measDemux/3', 't3/1'); add_line(ct, 'measDemux/5', 't5/1');
chartPath = [ct '/Sequencer'];
add_block('sflib/Chart', chartPath, 'Position', [220 20 420 440]);
local_build_chart(chartPath);
% chart inputs: 1 arm 2 fire 3 abort_op 4 manual 5 man_cmd 6 pc_meas 7 pact_meas 8 abort_code
%               9 estop 10 cont_ok 11 ign_mode
for i = 1:5, add_line(ct, sprintf('opDemux/%d', i), sprintf('Sequencer/%d', i)); end
add_line(ct, 'measDemux/2', 'Sequencer/6');
add_line(ct, 'measDemux/4', 'Sequencer/7');
add_line(ct, 'opDemux/6', 'Sequencer/9', 'autorouting', 'smart');
add_line(ct, 'cont_ok/1', 'Sequencer/10', 'autorouting', 'smart');
add_line(ct, 'opDemux/7', 'Sequencer/11', 'autorouting', 'smart');
am = [ct '/AbortMonitor'];
add_block('simulink/User-Defined Functions/MATLAB Function', am, 'Position', [520 300 680 400]);
local_set_mfb(am, sprintf([ ...
    'function code = AbortMonitor(meas, burn_window, tb, sid, LIM)\n' ...
    '%%ABORTMONITOR  Limit checks (see fcn/rde_abort_step.m).\n' ...
    'persistent st\n' ...
    'if isempty(st), st = rde_abort_init(); end\n' ...
    '[code, st] = rde_abort_step(meas, burn_window, tb, sid, st, LIM);\n']), ...
    {'LIM'}, 'Ts_ctrl', {'code', '1'});
add_line(ct, 'meas/1', 'AbortMonitor/1', 'autorouting', 'smart');
% chart outputs: 1 vcmd(7) 2 ignA 3 ignB 4 sid 5 abort_out 6 burn_window 7 act 8 tb
add_line(ct, 'Sequencer/6', 'AbortMonitor/2', 'autorouting', 'smart');
add_line(ct, 'Sequencer/8', 'AbortMonitor/3', 'autorouting', 'smart');
add_line(ct, 'Sequencer/4', 'AbortMonitor/4', 'autorouting', 'smart');
add_block('simulink/Discrete/Unit Delay', [ct '/CodeDelay'], 'SampleTime', 'Ts_ctrl', ...
    'InitialCondition', '0', 'Position', [720 335 755 365]);
add_line(ct, 'AbortMonitor/1', 'CodeDelay/1');
add_line(ct, 'CodeDelay/1', 'Sequencer/8', 'autorouting', 'smart');
add_block('simulink/Signal Routing/Mux', [ct '/ctrlMux'], 'Inputs', '[7 1 1 1 1 1 1]', 'Position', [520 20 525 260]);
for i = 1:7, add_line(ct, sprintf('Sequencer/%d', i), sprintf('ctrlMux/%d', i), 'autorouting', 'smart'); end
add_block('built-in/Outport', [ct '/ctrl'], 'Position', [600 130 620 150]);
add_line(ct, 'ctrlMux/1', 'ctrl/1');
end

function local_build_chart(chartPath)
% Stateflow sequencer. Timeline and interlocks follow the DES blowdown sequence (see README).
rt = sfroot;
ch = rt.find('-isa', 'Stateflow.Chart', 'Path', chartPath);
ch.ActionLanguage = 'MATLAB';
ch.ChartUpdate = 'DISCRETE';
ch.SampleTime = 'Ts_ctrl';
try, ch.UserSpecifiedStateTransitionExecutionOrder = true; catch, end
try, ch.InitializeOutput = false; catch, end   % outputs hold their value between steps
% ---- data ----
ins  = {'arm','1'; 'fire','1'; 'abort_op','1'; 'manual','1'; 'man_cmd','7'; 'pc_meas','1'; 'pact_meas','1'; 'abort_code','1'; ...
        'estop','1'; 'cont_ok','1'; 'ign_mode','1'};
outs = {'vcmd','7'; 'ignA','1'; 'ignB','1'; 'sid','1'; 'abort_out','1'; 'burn_window','1'; 'act','1'; 'tb','1'};
pars = {'seq_dt_ox','seq_dt_fuel','seq_dt_ign','seq_t_pulse','seq_dt_B','seq_t_burnrest','seq_t_lchk', ...
        'seq_t_vent_delay','seq_t_vent','lim_pc_light','lim_p_act_min','Ts_ctrl'};
for i = 1:size(ins,1)
    d = Stateflow.Data(ch); d.Name = ins{i,1}; d.Scope = 'Input'; d.DataType = 'double';
    d.Props.Array.Size = ins{i,2}; d.Port = i;
end
for i = 1:size(outs,1)
    d = Stateflow.Data(ch); d.Name = outs{i,1}; d.Scope = 'Output'; d.DataType = 'double';
    d.Props.Array.Size = outs{i,2}; d.Port = i;
    if strcmp(outs{i,2}, '1'), iv = '0'; else, iv = sprintf('zeros(%s,1)', outs{i,2}); end
    try, d.Props.InitialValue = iv; catch, end
end
for i = 1:numel(pars)
    d = Stateflow.Data(ch); d.Name = pars{i}; d.Scope = 'Parameter'; d.DataType = 'double';
end
% ---- states ----
W = 150; H = 70;
st = struct();
st.SAFE   = mkstate(ch, 'SAFE', [30 30 W H], ...
    'entry: vcmd(:) = 0; ignA = 0; ignB = 0; burn_window = 0; act = 0; abort_out = 0; tb = 0; sid = 0;');
st.MANUAL = mkstate(ch, 'MANUAL', [30 190 W H], ...
    'entry: act = 1; sid = 1;\nduring: vcmd(:) = man_cmd(:);');
st.ARMED  = mkstate(ch, 'ARMED', [260 30 W H], ...
    'entry: vcmd(:) = 0; act = 1; sid = 2;');
RUN = Stateflow.State(ch); RUN.Position = [500 20 520 620];
RUN.LabelString = sprintf('RUN\nduring: tb = tb + Ts_ctrl*burn_window;');
st.PRECHARGE = mkstate(RUN, 'PRECHARGE', [530 70 W H], 'entry: vcmd(1) = 1; vcmd(2) = 1; sid = 3;');
st.OX_OPEN   = mkstate(RUN, 'OX_OPEN',   [530 190 W H], 'entry: vcmd(5) = 1; vcmd(6) = 1; sid = 4;');
st.FUEL_OPEN = mkstate(RUN, 'FUEL_OPEN', [530 310 W H], 'entry: vcmd(3) = 1; vcmd(4) = 1; sid = 5;');
st.IGN_A     = mkstate(RUN, 'IGN_A',     [530 430 W H], 'entry: ignA = 1; burn_window = 1; tb = 0; sid = 6;');
st.WAIT_A    = mkstate(RUN, 'WAIT_A',    [760 430 W H], 'entry: ignA = 0; sid = 6;');
st.IGN_B     = mkstate(RUN, 'IGN_B',     [760 310 W H], 'entry: ignB = 1; sid = 7;');
st.BURN      = mkstate(RUN, 'BURN',      [760 170 W H], 'entry: ignB = 0; sid = 7;');
st.SHUTDOWN  = mkstate(ch, 'SHUTDOWN',   [1100 170 W H], ...
    'entry: vcmd(1:6) = 0; ignA = 0; ignB = 0; burn_window = 0; sid = 8;');
st.VENT      = mkstate(ch, 'VENT',       [1100 310 W H], 'entry: vcmd(7) = 1; sid = 10;');
st.COMPLETE  = mkstate(ch, 'COMPLETE',   [1100 450 W H], 'entry: vcmd(7) = 0; sid = 11;');
st.ABORT     = mkstate(ch, 'ABORT',      [260 520 W+40 H+10], ...
    'entry: vcmd(:) = 0; ignA = 0; ignB = 0; burn_window = 0; act = 1; sid = 9;');
% ---- default transitions ----
mkdefault(ch, st.SAFE);
mkdefault(RUN, st.PRECHARGE);
% ---- transitions (execution order = priority within the source) ----
mktr(ch, st.SAFE,   st.MANUAL, '[manual > 0.5 && arm < 0.5]', 1);
mktr(ch, st.SAFE,   st.ARMED,  '[arm > 0.5]', 2);
mktr(ch, st.MANUAL, st.SAFE,   '[manual < 0.5]', 1);
mktr(ch, st.ARMED,  st.ABORT,  '[estop > 0.5]{abort_out = 9;}', 1);
mktr(ch, st.ARMED,  st.SAFE,   '[arm < 0.5]', 2);
mktr(ch, st.ARMED,  st.ABORT,  '[fire > 0.5 && ign_mode > 0.5 && cont_ok < 0.5]{abort_out = 10;}', 3);
mktr(ch, st.ARMED,  RUN,       '[fire > 0.5 && pact_meas >= lim_p_act_min]', 4);
mktr(ch, st.ARMED,  st.ABORT,  '[fire > 0.5]{abort_out = 5;}', 5);
mktr(ch, RUN,       st.ABORT,  '[estop > 0.5]{abort_out = 9;}', 1);
mktr(ch, RUN,       st.ABORT,  '[abort_op > 0.5]{abort_out = 7;}', 2);
mktr(ch, RUN,       st.ABORT,  '[abort_code > 0.5]{abort_out = abort_code;}', 3);
mktr(ch, RUN,       st.ABORT,  '[arm < 0.5]{abort_out = 8;}', 4);
mktr(RUN, st.PRECHARGE, st.OX_OPEN,   'after(seq_dt_ox,sec)', 1);
mktr(RUN, st.OX_OPEN,   st.FUEL_OPEN, 'after(seq_dt_fuel,sec)', 1);
mktr(RUN, st.FUEL_OPEN, st.IGN_A,     'after(seq_dt_ign,sec)', 1);
mktr(RUN, st.IGN_A,     st.WAIT_A,    'after(seq_t_pulse,sec)', 1);
mktr(RUN, st.WAIT_A,    st.IGN_B,     'after(seq_dt_B,sec)', 1);
mktr(RUN, st.IGN_B,     st.BURN,      'after(seq_t_pulse,sec)', 1);
mktr(ch, st.BURN,      st.ABORT,     '[after(seq_t_lchk,sec) && pc_meas < lim_pc_light]{abort_out = 1;}', 1);
mktr(ch, st.BURN,      st.SHUTDOWN,  'after(seq_t_burnrest,sec)', 2);
mktr(ch, st.SHUTDOWN,  st.VENT,      'after(seq_t_vent_delay,sec)', 1);
mktr(ch, st.VENT,      st.COMPLETE,  'after(seq_t_vent,sec)', 1);
mktr(ch, st.COMPLETE,  st.SAFE,      '[arm < 0.5]', 1);
mktr(ch, st.ABORT,     st.SAFE,      '[arm < 0.5 && abort_op < 0.5 && estop < 0.5]', 1);
end

function s = mkstate(parent, name, pos, actions)
s = Stateflow.State(parent);
s.Position = pos;
s.LabelString = sprintf([name '\n' actions]);
end

function mkdefault(parent, dst)
t = Stateflow.Transition(parent);
t.Destination = dst;
t.DestinationOClock = 0;
p = dst.Position;
t.SourceEndpoint = [p(1) + 20, p(2) - 25];
t.MidPoint = [p(1) + 20, p(2) - 12];
end

function t = mktr(parent, src, dst, label, order)
t = Stateflow.Transition(parent);
t.Source = src;
t.Destination = dst;
t.LabelString = label;
try, t.ExecutionOrder = order; catch, end
end

function local_dashboard(mdl)
% Operator panel: ARM / MANUAL / E-STOP / ignition toggles and FIRE / ABORT push buttons bound to
% the panel constants in Operator. Cosmetic settings are wrapped in try/catch: the model works
% without the dashboard (use the constants or rde_run).
items = {'Toggle Switch','ARM','OP_ARM',[40 770 120 830],{'ARMED','SAFE'}; ...
         'Push Button','FIRE','OP_FIRE',[140 780 220 820],{}; ...
         'Push Button','ABORT','OP_ABORT',[240 780 320 820],{}; ...
         'Toggle Switch','MANUAL','OP_MANUAL',[340 770 420 830],{'MANUAL','AUTO'}; ...
         'Toggle Switch','ESTOP','OP_ESTOP',[440 770 520 830],{'E-STOP','RUN'}; ...
         'Toggle Switch','IGN_MCU','OP_IGNMODE',[540 770 620 830],{'MCU IGN','TIMER IGN'}};
for i = 1:size(items,1)
    try
        b = [mdl '/Panel_' items{i,2}];
        add_block(['simulink_hmi_blocks/' items{i,1}], b, 'Position', items{i,4});
        bi = Simulink.HMI.ParamSourceInfo;
        bi.BlockPath = Simulink.BlockPath([mdl '/Operator/' items{i,3}]);
        bi.ParamName = 'Value';
        set_param(b, 'Binding', bi);
        try, set_param(b, 'LabelPosition', 'Hide'); catch, end
        if strcmp(items{i,1}, 'Push Button')
            try, set_param(b, 'OnValue', '1'); catch, end
            try, set_param(b, 'ButtonText', items{i,2}); catch, end
        else
            lab = items{i,5};
            try, set_param(b, 'States', struct('Value', {1, 0}, 'Label', lab)); catch, end
        end
    catch err
        warning('build_rde_testbed:dashboard', 'Dashboard control %s not created (%s). Use OP_%s in the workspace.', ...
            items{i,2}, err.message, items{i,2});
    end
end
try
    a = Simulink.Annotation([mdl '/panel_title']);
    a.Text = 'Operator panel (live during Run)'; a.Position = [40 745 400 762]; a.FontWeight = 'bold';
catch
end
end

function local_quicklook(mdl)
% Quick look: Dashboard Scopes on the canvas that draw the recorded SMT channels live while the
% model runs, below the operator panel so nothing covers the diagram. Signals are taken inside
% Telemeter_SMT (what the telemetry carries, not plant truth) and also logged to the Simulation
% Data Inspector (logsout) for scrolling back through a run.
sm = [mdl '/Telemeter_SMT'];
% selectors and unit gains inside the telemeter subsystem
add_block('simulink/Signal Routing/Selector', [sm '/qlTankSel'], 'InputPortWidth', '22', 'Indices', '[1 2]', 'Position', [320 170 350 200]);
add_line(sm, 'smt/1', 'qlTankSel/1', 'autorouting', 'smart');
add_block('simulink/Signal Routing/Selector', [sm '/qlStateSel'], 'InputPortWidth', '23', 'Indices', '10', 'Position', [320 520 350 550]);
add_line(sm, 'status/1', 'qlStateSel/1', 'autorouting', 'smart');
G = {'qlTankMPa','qlTankSel/1',[380 170 410 200]; 'qlPlenMPa','pSel/1',[380 250 410 280]};
for i = 1:size(G,1)
    add_block('simulink/Math Operations/Gain', [sm '/' G{i,1}], 'Gain', '1e-6', 'Position', G{i,3});
    add_line(sm, G{i,2}, [G{i,1} '/1']);
end
% demux to named scalar signals (legend names on the scopes)
D = {'qlTankDemux','qlTankMPa/1',{'CH4 tank line','O2 tank line'},[440 165 445 205]; ...
     'qlPlenDemux','qlPlenMPa/1',{'plenum f1','plenum f2','plenum O2','chamber p_c','throat p_th'},[440 235 445 305]; ...
     'qlWallDemux','tSel/1',{'wall TC chamber','wall TC throat'},[440 335 445 375]; ...
     'qlStateDemux','qlStateSel/1',{'sequencer state'},[440 520 445 550]};
for i = 1:size(D,1)
    n = numel(D{i,3}); b = [sm '/' D{i,1}];
    if n > 1
        add_block('simulink/Signal Routing/Demux', b, 'Outputs', num2str(n), 'Position', D{i,4});
    else
        add_block('simulink/Signal Attributes/Signal Conversion', b, 'Position', D{i,4} + [0 0 25 0]);
    end
    add_line(sm, D{i,2}, [D{i,1} '/1']);
    ph = get_param(b, 'PortHandles');
    for k = 1:n
        t = [sm '/' D{i,1} '_T' num2str(k)];
        pp = get_param(ph.Outport(k), 'Position');
        add_block('built-in/Terminator', t, 'Position', [600 pp(2)-5 610 pp(2)+5], 'ShowName', 'off');
        l = add_line(sm, sprintf('%s/%d', D{i,1}, k), [D{i,1} '_T' num2str(k) '/1']);
        set_param(l, 'Name', D{i,3}{k});
        set_param(ph.Outport(k), 'DataLogging', 'on');
    end
end
try
    an = Simulink.Annotation([sm '/ql_note']); an.Text = 'Quick-look signals, bound to the scopes under the top-level diagram and logged to the Data Inspector';
    an.Position = [320 120 760 140];
catch
end
% the scopes on the canvas
S = {'Tank line pressure, MPa','qlTankDemux',2,[0 14],[40 885 340 1055]; ...
     'Plenum and chamber pressure, MPa','qlPlenDemux',5,[0 0.8],[360 885 660 1055]; ...
     'Wall temperature, K','qlWallDemux',2,[250 1600],[680 885 980 1055]; ...
     'Sequencer state (0 SAFE ... 7 BURN ... 11 COMPLETE)','qlStateDemux',1,[0 12],[1000 885 1300 1055]};
for i = 1:size(S,1)
    try
        b = [mdl '/QuickLook_' num2str(i)];
        add_block('simulink_hmi_blocks/Dashboard Scope', b, 'Position', S{i,5});
        sig = cell(1, S{i,3});
        for k = 1:S{i,3}
            q = Simulink.HMI.SignalSpecification;
            q.BlockPath = Simulink.BlockPath([sm '/' S{i,2}]);
            q.OutputPortIndex = k;
            sig{k} = q;
        end
        set_param(b, 'Binding', sig);
        try, set_param(b, 'TimeSpan', '20'); catch, end
        try, set_param(b, 'Ymin', num2str(S{i,4}(1)), 'Ymax', num2str(S{i,4}(2))); catch, end
        try, set_param(b, 'LegendPosition', 'Top'); catch, end
        try, set_param(b, 'LabelPosition', 'Hide'); catch, end
        a = Simulink.Annotation([mdl '/ql_title' num2str(i)]);
        a.Text = S{i,1}; a.Position = [S{i,5}(1) S{i,5}(2)-17 S{i,5}(3) S{i,5}(2)-3];
    catch err
        warning('build_rde_testbed:quicklook', 'Quick-look scope %d not created (%s).', i, err.message);
    end
end
try
    a = Simulink.Annotation([mdl '/ql_heading']);
    a.Text = 'Quick look: recorded SMT channels, drawn live during Run (also logged to the Data Inspector)';
    a.Position = [40 845 900 862]; a.FontWeight = 'bold';
catch
end
end
