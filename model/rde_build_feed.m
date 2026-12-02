function rde_build_feed(mdl, pos)
%RDE_BUILD_FEED  Build the FeedSystem subsystem: the RDE branch of the DES propellant storage and
%   feed subsystem, laid out after Kawasaki et al. 2022 Fig. 9 and Goto et al. 2023 Fig. 4.
%
%   Flow path (left to right, one row per gas):
%     CH4: FT -> F1a -> FFL1 -> F2a||F2b (motor) -> RFa||RFb (pneumatic) -> RFO -> RFC -> RDE
%     O2 : OTa+OTb+OTc -> O1a-c -> OFL1 -> O2a||O2b (motor) -> ROa||ROb (pneumatic) -> ROO -> ROC -> RDE
%     N2 : NT -> NV1 -> NFL1 -> NRG -> RSa (drives RFa, ROa), RSb (drives RFb, ROb);  NRF vent
%   The line signal carried along each row is [p; rho; T; x]: tank pressure, density and
%   temperature, and x = effective opening of the valves passed so far (1 at the tank).
%   Every component calls the same function as the reference simulation (fcn/rde_*.m).
%
%   Ports:  in 1 ctrl (13: RSa RSb F2a F2b O2a O2b NRF ignA ignB state abort burn_window act)
%           in 2 fa (fault active)
%           out 1 feed [mdot_f mdot_o T_f T_o] to the engine
%           out 2 sig  [p_tf p_to pt_f pt_o T_f T_o p_act x_f x_o xc(8) p_n] for instrumentation
fs = [mdl '/FeedSystem'];
add_block('built-in/Subsystem', fs, 'Position', pos);
local_mask(fs, 'Propellant feed system\n(Kawasaki 2022 Fig. 9, RDE branch)');
add_block('built-in/Inport', [fs '/ctrl'], 'Position', [20 873 50 887]);
add_block('built-in/Inport', [fs '/fa'],   'Position', [20 1103 50 1117]);
local_goto(fs, 'Goto_fa', 'fa', [90 1100 130 1120], 'fa/1');
add_block('simulink/Signal Routing/Demux', [fs '/cmdDemux'], 'Outputs', '13', 'Position', [90 820 95 1080], 'ShowName', 'off');
add_line(fs, 'ctrl/1', 'cmdDemux/1');
tags = {'cmdRSa','cmdRSb','cmdF2a','cmdF2b','cmdO2a','cmdO2b','cmdNRF'};
for k = 1:7
    local_goto_at(fs, tags{k}, 'cmdDemux', k);
end
for k = 8:12
    ph = get_param([fs '/cmdDemux'], 'PortHandles'); pt = get_param(ph.Outport(k), 'Position');
    add_block('simulink/Sinks/Terminator', sprintf('%s/tcmd%d', fs, k), 'Position', [pt(1)+30 pt(2)-6 pt(1)+42 pt(2)+6], 'ShowName', 'off');
    add_line(fs, sprintf('cmdDemux/%d', k), sprintf('tcmd%d/1', k));
end
local_goto_at(fs, 'act', 'cmdDemux', 13);

%% ---- propellant rows ---------------------------------------------------------------------------
%       suffix gas  tank block  tank label                                      hand valve   filter  motor a/b      pneu a/b      orifice  check  k_motor k_pneu
rows = {'f', 'CH4', 'FT', 'FT\nCH4  9.4 L (9.64 L corrected)',                 'F1a',       'FFL1', 'F2a','F2b',  'RFa','RFb',  'RFO',   'RFC',  1, 5; ...
        'o', 'O2',  'OT', 'OTa + OTb + OTc\nO2  3 x 8.6 L (26.2 L corrected)', 'O1a-O1c',   'OFL1', 'O2a','O2b',  'ROa','ROb',  'ROO',   'ROC',  3, 7};
y0 = [80 330];
for r = 1:2
    s = rows{r,1}; y = y0(r);
    tk = rows{r,3}; hv = rows{r,5}; fl = rows{r,6};
    mp = [rows{r,7} ' || ' rows{r,8}];  pp = [rows{r,9} ' || ' rows{r,10}];
    or = rows{r,11}; cv = rows{r,12};
    local_gas_tank([fs '/' tk], s, rows{r,2}, [110 y 270 y+100], rows{r,4});
    local_pass([fs '/' hv], [310 y+30 400 y+70], sprintf('%s\\nhand valve (open)', hv));
    local_pass([fs '/' fl], [440 y+30 530 y+70], sprintf('%s\\nfilter', fl));
    local_pair([fs '/' mp], [640 y 780 y+100], rows{r,7}, rows{r,8}, rows{r,13}, 'motor');
    local_pair([fs '/' pp], [960 y 1100 y+100], rows{r,9}, rows{r,10}, rows{r,14}, 'pneumatic');
    local_orifice([fs '/' or], [1180 y+10 1300 y+60], s, or);
    add_block('simulink/Discontinuities/Saturation', [fs '/' cv], 'UpperLimit', 'inf', 'LowerLimit', '0', ...
        'Position', [1350 y+20 1400 y+50]);
    set_param([fs '/' cv], 'AttributesFormatString', 'check valve');
    for c = {{tk, hv}, {hv, fl}, {fl, mp}, {mp, pp}, {pp, or}, {or, cv}}
        add_line(fs, [c{1}{1} '/1'], [c{1}{2} '/1'], 'autorouting', 'smart');
    end
    % motor valve pair: commands, actuator power (arming permission), fault flag
    local_from_at(fs, ['cmd' rows{r,7}], mp, 2);
    local_from_at(fs, ['cmd' rows{r,8}], mp, 3);
    local_from_at(fs, 'act', mp, 4, ['_' s]);
    local_from_at(fs, 'fa',  mp, 5, ['_m' s]);
    % pneumatic pair: valve a driven by RSa, valve b by RSb; no electric power needed
    local_from_at(fs, 'pneuA', pp, 2, ['_' s]);
    local_from_at(fs, 'pneuB', pp, 3, ['_' s]);
    ph = get_param([fs '/' pp], 'PortHandles'); pt = get_param(ph.Inport(4), 'Position');
    add_block('simulink/Sources/Constant', sprintf('%s/pow_%s', fs, s), 'Value', '1', ...
        'Position', [pt(1)-70 pt(2)-9 pt(1)-40 pt(2)+9], 'ShowName', 'off');
    add_line(fs, ['pow_' s '/1'], [pp '/4']);
    local_from_at(fs, 'fa',  pp, 5, ['_p' s]);
    % taps: valve positions, line state, transducer pressure, delivered flow
    local_goto_at(fs, ['x' rows{r,7}],  mp, 2);
    local_goto_at(fs, ['x' rows{r,8}],  mp, 3);
    local_goto_at(fs, ['x' rows{r,9}],  pp, 2);
    local_goto_at(fs, ['x' rows{r,10}], pp, 3);
    local_goto(fs, ['Goto_ps_' s], ['ps_' s], [1250 y+80 1300 y+96], [or '/2']);
    local_goto_at(fs, ['mdot_' s], cv, 1);
    local_goto(fs, ['Goto_line_' s], ['line_' s], [300 y-10 360 y+6],  [tk '/1']);
    local_goto(fs, ['Goto_xe_' s],   ['xe_' s],   [1120 y-18 1170 y-2], [pp '/1']);
    % the flow drawn from the tank closes its mass and energy balance
    local_from_at(fs, ['mdot_' s], tk, 1, '_tank');
end

%% ---- N2 actuation row -------------------------------------------------------------------------
y = 590;
local_n2_tank([fs '/NT'], [110 y 270 y+100]);
local_pass([fs '/NV1'],  [310 y+30 400 y+70], 'NV1\nhand valve (open)');
local_pass([fs '/NFL1'], [440 y+30 530 y+70], 'NFL1\nfilter');
add_line(fs, 'NT/1', 'NV1/1', 'autorouting', 'smart');
add_line(fs, 'NV1/1', 'NFL1/1', 'autorouting', 'smart');
add_block('simulink/Signal Routing/Selector', [fs '/p_sel'], 'InputPortWidth', '4', 'Indices', '1', ...
    'Position', [570 y+35 600 y+65], 'ShowName', 'off');
add_line(fs, 'NFL1/1', 'p_sel/1');
ng = [fs '/NRG'];
add_block('built-in/Subsystem', ng, 'Position', [740 y+15 860 y+85]);
local_mask(ng, 'NRG\npressure regulator');
local_inports(ng, {'p_n','act','fa'});
local_mfb([ng '/Regulator'], [120 30 260 150], sprintf([ ...
    'function p_act = Regulator(p_n, act, fa, P, FLT)\n' ...
    '%%NRG pressure regulator (see fcn/rde_regulator.m). Output: actuation pressure.\n' ...
    'fault = fa > 0.5 && FLT.enabled > 0.5;\n' ...
    'p_fail = 0; if fault, p_fail = FLT.p_act_fail; end\n' ...
    'p_act = rde_regulator(p_n, act > 0.5, fault, P.p_reg, p_fail);\n']), {'P','FLT'}, {});
local_wire(ng, {'p_n/1','Regulator/1'; 'act/1','Regulator/2'; 'fa/1','Regulator/3'});
add_block('built-in/Outport', [ng '/p_act'], 'Position', [320 80 340 100]);
add_line(ng, 'Regulator/1', 'p_act/1');
add_line(fs, 'p_sel/1', 'NRG/1');
local_goto(fs, 'Goto_p_n', 'p_n', [620 y-5 670 y+11], 'p_sel/1');
local_from_at(fs, 'act', 'NRG', 2, '_nrg');
local_from_at(fs, 'fa',  'NRG', 3, '_nrg');
% RSa / RSb solenoid valves, fed from the regulator
nm = {'RSa','RSb'}; ab = 'AB';
for k = 1:2
    rs = [fs '/' nm{k}];
    yk = y - 50 + 95*k;
    add_block('built-in/Subsystem', rs, 'Position', [1060 yk 1200 yk+60]);
    local_mask(rs, sprintf('%s solenoid\\n-> RF%s + RO%s', nm{k}, lower(ab(k)), lower(ab(k))));
    local_inports(rs, {'cmd','p_act'});
    local_mfb([rs '/Solenoid'], [120 30 260 110], sprintf([ ...
        'function pneu = Solenoid(cmd, p_act, P)\n' ...
        '%%RS solenoid valve (see fcn/rde_solenoid.m): N2 to its pair of pneumatic ball valves.\n' ...
        'pneu = rde_solenoid(cmd, p_act, P.p_open_min);\n']), {'P'}, {});
    local_wire(rs, {'cmd/1','Solenoid/1'; 'p_act/1','Solenoid/2'});
    add_block('built-in/Outport', [rs '/pneu'], 'Position', [320 60 340 80]);
    add_line(rs, 'Solenoid/1', 'pneu/1');
    local_from_at(fs, ['cmd' nm{k}], nm{k}, 1);
    add_line(fs, 'NRG/1', [nm{k} '/2'], 'autorouting', 'smart');
    local_goto_at(fs, ['pneu' ab(k)], nm{k}, 1);
end
local_goto(fs, 'Goto_p_act', 'p_act', [900 y+10 960 y+26], 'NRG/1');
% NRF vent, drains NT after the experiment
nv = [fs '/NRF'];
add_block('built-in/Subsystem', nv, 'Position', [310 y+140 420 y+200]);
local_mask(nv, 'NRF\nvent valve');
local_inports(nv, {'cmd','act','p_n'});
local_mfb([nv '/Vent'], [120 30 260 150], sprintf([ ...
    'function mdot = Vent(cmd, act, p_n, P)\n' ...
    '%%NRF N2 vent (see fcn/rde_vent.m); opens only after the experiment.\n' ...
    'mdot = rde_vent(cmd, act > 0.5, p_n, P.A_vent, P.R_n, P.T_amb);\n']), {'P'}, {});
local_wire(nv, {'cmd/1','Vent/1'; 'act/1','Vent/2'; 'p_n/1','Vent/3'});
add_block('built-in/Outport', [nv '/mdot'], 'Position', [320 80 340 100]);
add_line(nv, 'Vent/1', 'mdot/1');
local_from_at(fs, 'cmdNRF', 'NRF', 1);
local_from_at(fs, 'act', 'NRF', 2, '_nrf');
local_from_at(fs, 'p_n', 'NRF', 3, '_nrf');
local_goto_at(fs, 'mdot_vent', 'NRF', 1);
local_from_at(fs, 'mdot_vent', 'NT', 1);

%% ---- signals leaving the feed system --------------------------------------------------------------
ins = [fs '/Taps'];
add_block('simulink/User-Defined Functions/MATLAB Function', ins, 'Position', [1800 60 1940 560]);
rde_set_mfb(ins, sprintf([ ...
    'function [feed, sig] = Taps(line_f, line_o, ps_f, ps_o, p_act, xe_f, xe_o, xF2a, xF2b, xO2a, xO2b, xRFa, xRFb, xROa, xROb, p_n, mdot_f, mdot_o)\n' ...
    '%%TAPS  Flows to the RDE after the check valves, and the tapped physical values\n' ...
    '%%   [p_tf p_to pt_f pt_o T_f T_o p_act x_f x_o xc(8) p_n] for instrumentation.\n' ...
    'feed = [mdot_f; mdot_o; line_f(3); line_o(3)];\n' ...
    'sig = [line_f(1); line_o(1); ps_f; ps_o; line_f(3); line_o(3); p_act; xe_f(4); xe_o(4); ...\n' ...
    '       xF2a; xF2b; xO2a; xO2b; xRFa; xRFb; xROa; xROb; p_n];\n']), {}, '', {'feed','4'; 'sig','18'});
tin = {'line_f','line_o','ps_f','ps_o','p_act','xe_f','xe_o','xF2a','xF2b','xO2a','xO2b','xRFa','xRFb','xROa','xROb','p_n','mdot_f','mdot_o'};
for k = 1:numel(tin)
    local_from_at(fs, tin{k}, 'Taps', k, '_tap');
end
add_block('built-in/Outport', [fs '/feed'], 'Position', [2000 180 2020 200]);
add_block('built-in/Outport', [fs '/sig'],  'Position', [2000 430 2020 450]);
add_line(fs, 'Taps/1', 'feed/1');
add_line(fs, 'Taps/2', 'sig/1');

%% ---- notes -------------------------------------------------------------------------------------------
try
    a = Simulink.Annotation([fs '/n1']);
    a.Text = sprintf(['Not modelled (closed during the RDE run): fill valves F3/O3/N3, quick connectors FQC/OQC/NQC, ' ...
        'and the PDE branch (FRG, ORG, PFa/b, POa/b, POC, POSa/b).\n' ...
        'Line signal = [p rho T x]; x = effective opening of the valves passed so far. ' ...
        'The tank-to-transducer line and filter loss is lumped in the orifice block (k_line, fitted to Fig. 9b).']);
    a.Position = [300 860 1400 910];
catch
end
end

%% ===================================================================================================
function local_gas_tank(tk, s, gas, pos, label)
V = ['P.V_' s]; hA = ['P.hA_' s];
add_block('built-in/Subsystem', tk, 'Position', pos);
local_mask(tk, label);
add_block('built-in/Inport', [tk '/mdot_out'], 'Position', [20 150 40 170]);
add_block('simulink/Continuous/Integrator', [tk '/m'], 'InitialCondition', ['P.x0(P.idx.m_' s ')'], 'Position', [280 40 310 70]);
add_block('simulink/Continuous/Integrator', [tk '/T'], 'InitialCondition', ['P.x0(P.idx.T_' s ')'], 'Position', [280 110 310 140]);
local_mfb([tk '/EOS'], [370 40 500 140], sprintf([ ...
    'function line = EOS(m, T, P)\n' ...
    '%%Real-gas state from the CoolProp tables (see fcn/rde_gas_tank.m). line = [p; rho; T; x = 1]\n' ...
    '[p, rho] = rde_gas_tank(m, T, 0, %s, %s, P.T_amb, P.tab.%s, P.tab);\n' ...
    'line = [p; rho; T; 1];\n'], V, hA, gas), {'P'}, {'line','4'});
local_mfb([tk '/Balance'], [100 40 220 190], sprintf([ ...
    'function [dm, dT] = Balance(m, T, mdot_out, P)\n' ...
    '%%Mass and real-gas energy balance of the tank (see fcn/rde_gas_tank.m).\n' ...
    '[~, ~, dm, dT] = rde_gas_tank(m, T, mdot_out, %s, %s, P.T_amb, P.tab.%s, P.tab);\n'], V, hA, gas), {'P'}, {});
add_block('built-in/Outport', [tk '/line'], 'Position', [560 80 580 100]);
local_wire(tk, {'m/1','EOS/1'; 'T/1','EOS/2'; 'EOS/1','line/1'; 'mdot_out/1','Balance/3'; ...
                'Balance/1','m/1'; 'Balance/2','T/1'; 'm/1','Balance/1'; 'T/1','Balance/2'});
end

function local_n2_tank(nt, pos)
add_block('built-in/Subsystem', nt, 'Position', pos);
local_mask(nt, 'NT\nN2  3.4 L (3.53 L corrected)');
add_block('built-in/Inport', [nt '/mdot_vent'], 'Position', [20 120 40 140]);
add_block('simulink/Continuous/Integrator', [nt '/m'], 'InitialCondition', 'P.x0(P.idx.m_n)', 'Position', [280 40 310 70]);
local_mfb([nt '/EOS'], [370 30 500 90], sprintf([ ...
    'function line = EOS(m, P)\n' ...
    '%%N2 tank pressure, isothermal (see fcn/rde_n2_tank.m). line = [p; rho; T; 1]\n' ...
    '[p, ~] = rde_n2_tank(m, 0, P.V_n, P.T_amb, P.tab.N2, P.tab);\n' ...
    'line = [p; m / P.V_n; P.T_amb; 1];\n']), {'P'}, {'line','4'});
local_mfb([nt '/Balance'], [100 90 220 160], sprintf([ ...
    'function dm = Balance(m, mdot_vent, P)\n' ...
    '%%N2 mass balance (vent only).\n' ...
    '[~, dm] = rde_n2_tank(m, mdot_vent, P.V_n, P.T_amb, P.tab.N2, P.tab);\n']), {'P'}, {});
add_block('built-in/Outport', [nt '/line'], 'Position', [560 50 580 70]);
local_wire(nt, {'m/1','EOS/1'; 'EOS/1','line/1'; 'mdot_vent/1','Balance/2'; 'Balance/1','m/1'; 'm/1','Balance/1'});
end

function local_pass(b, pos, label)
add_block('built-in/Subsystem', b, 'Position', pos);
local_mask(b, label);
add_block('built-in/Inport', [b '/in'], 'Position', [20 40 40 60]);
add_block('built-in/Outport', [b '/out'], 'Position', [120 40 140 60]);
add_line(b, 'in/1', 'out/1');
end

function local_pair(b, pos, na, nb, k, kind)
% Two valves in parallel (redundant pair); the pair multiplies the line opening x (series).
add_block('built-in/Subsystem', b, 'Position', pos);
local_mask(b, sprintf('%s || %s\\n%s valves', na, nb, kind));
local_inports(b, {'line','tgt_a','tgt_b','powered','fa'});
local_valve([b '/' na], [160 30 280 110], na, k, kind);
local_valve([b '/' nb], [160 150 280 230], nb, k+1, kind);
local_wire(b, {'tgt_a/1',[na '/1']; 'powered/1',[na '/2']; 'fa/1',[na '/3']; ...
               'tgt_b/1',[nb '/1']; 'powered/1',[nb '/2']; 'fa/1',[nb '/3']});
local_mfb([b '/Parallel'], [360 60 480 180], sprintf([ ...
    'function lo = Parallel(li, xa, xb)\n' ...
    '%%Parallel pair opening 1-(1-xa)(1-xb) (fcn/rde_pair.m), in series with the valves upstream.\n' ...
    'lo = li;\n' ...
    'lo(4) = li(4) * rde_pair(xa, xb);\n']), {}, {'lo','4'});
add_block('built-in/Outport', [b '/line_out'], 'Position', [540 110 560 130]);
add_block('built-in/Outport', [b '/x_' na], 'Position', [540 170 560 190]);
add_block('built-in/Outport', [b '/x_' nb], 'Position', [540 220 560 240]);
local_wire(b, {'line/1','Parallel/1'; [na '/1'],'Parallel/2'; [nb '/1'],'Parallel/3'; 'Parallel/1','line_out/1'; ...
               [na '/1'], ['x_' na '/1']; [nb '/1'], ['x_' nb '/1']});
end

function local_valve(v, pos, name, k, kind)
add_block('built-in/Subsystem', v, 'Position', pos);
m = Simulink.Mask.create(v);
m.addParameter('Name', 'k', 'Prompt', 'Valve index (1 F2a 2 F2b 3 O2a 4 O2b 5 RFa 6 RFb 7 ROa 8 ROb)', ...
    'Value', num2str(k), 'Evaluate', 'on', 'Tunable', 'off');
m.Display = sprintf('disp(''%s\\n%s'')', name, kind);
local_inports(v, {'tgt','powered','fa'});
add_block('simulink/Continuous/Integrator', [v '/position'], 'InitialCondition', 'P.x0(P.idx.v(k))', 'Position', [320 40 350 70]);
local_mfb([v '/Actuator'], [130 30 260 150], sprintf([ ...
    'function [dx, xc] = Actuator(xv, tgt, powered, fa, P, FLT, k)\n' ...
    '%%Valve travel (see fcn/rde_valve.m): stroke-limited servo; fault modes stuck closed/open, frozen.\n' ...
    'mode = 0;\n' ...
    'if fa > 0.5 && FLT.enabled > 0.5, mode = FLT.valve_mode(k); end\n' ...
    'dx = rde_valve(xv, tgt, powered > 0.5, P.stroke(k), P.tau_v, mode);\n' ...
    'xc = min(max(xv, 0), 1);\n']), {'P','FLT','k'}, {});
local_wire(v, {'position/1','Actuator/1'; 'tgt/1','Actuator/2'; 'powered/1','Actuator/3'; 'fa/1','Actuator/4'; ...
               'Actuator/1','position/1'});
add_block('built-in/Outport', [v '/x'], 'Position', [320 120 340 140]);
add_line(v, 'Actuator/2', 'x/1');
end

function local_orifice(b, pos, s, name)
add_block('built-in/Subsystem', b, 'Position', pos);
if s == 'f', d = '1.9'; else, d = '3.7'; end
local_mask(b, sprintf('%s orifice d%s mm\\nEq. 2 + line loss', name, d));
add_block('built-in/Inport', [b '/line'], 'Position', [20 50 40 70]);
local_mfb([b '/Orifice'], [100 30 240 110], sprintf([ ...
    'function [mdot, ps] = Orifice(line, P)\n' ...
    '%%Flow-control orifice, Goto 2023 Eq. 2, with the tank-to-tap line loss (see fcn/rde_line_orifice.m).\n' ...
    '%%ps: pressure seen by the tank transducer.\n' ...
    '[mdot, ps] = rde_line_orifice(line(1), line(2), line(4), P.Cm_%s, P.A_ori_%s, P.gam_%s, P.R_%s, line(3), P.k_line_%s);\n'], ...
    s, s, s, s, s), {'P'}, {});
add_block('built-in/Outport', [b '/mdot'], 'Position', [300 45 320 65]);
add_block('built-in/Outport', [b '/p_tap'], 'Position', [300 85 320 105]);
local_wire(b, {'line/1','Orifice/1'; 'Orifice/1','mdot/1'; 'Orifice/2','p_tap/1'});
end

function local_mfb(b, pos, code, params, outsizes)
add_block('simulink/User-Defined Functions/MATLAB Function', b, 'Position', pos);
if isempty(outsizes), outsizes = cell(0,2); end
rde_set_mfb(b, code, params, '', outsizes);
end

function local_mask(b, label)
m = Simulink.Mask.create(b);
m.Display = sprintf('disp(''%s'')', label);
end

function local_inports(b, names)
for i = 1:numel(names)
    add_block('built-in/Inport', [b '/' names{i}], 'Position', [20 20+40*i 40 40+40*i]);
end
end

function local_wire(b, pairs)
for i = 1:size(pairs,1), add_line(b, pairs{i,1}, pairs{i,2}, 'autorouting', 'smart'); end
end

function local_from(p, name, tag, pos)
add_block('simulink/Signal Routing/From', [p '/' name], 'GotoTag', tag, 'Position', pos, 'ShowName', 'off');
end

function local_goto(p, name, tag, pos, src)
add_block('simulink/Signal Routing/Goto', [p '/' name], 'GotoTag', tag, 'Position', pos, 'ShowName', 'off');
add_line(p, src, [name '/1'], 'autorouting', 'smart');
end

function local_from_at(p, tag, dst, port, suffix)
% From block placed directly left of input port 'port' of block dst, wired straight.
if nargin < 5, suffix = ''; end
ph = get_param([p '/' dst], 'PortHandles'); pt = get_param(ph.Inport(port), 'Position');
w = 16 + 7*numel(tag);
name = ['From_' tag suffix '_' strrep(strrep(dst, ' ', ''), '|', '')];
add_block('simulink/Signal Routing/From', [p '/' name], 'GotoTag', tag, ...
    'Position', [pt(1)-25-w pt(2)-8 pt(1)-25 pt(2)+8], 'ShowName', 'off');
add_line(p, [name '/1'], sprintf('%s/%d', dst, port));
end

function local_goto_at(p, tag, src, port)
% Goto block placed directly right of output port 'port' of block src, wired straight.
ph = get_param([p '/' src], 'PortHandles'); pt = get_param(ph.Outport(port), 'Position');
w = 16 + 7*numel(tag);
name = ['Goto_' tag];
add_block('simulink/Signal Routing/Goto', [p '/' name], 'GotoTag', tag, ...
    'Position', [pt(1)+25 pt(2)-8 pt(1)+25+w pt(2)+8], 'ShowName', 'off');
add_line(p, sprintf('%s/%d', src, port), [name '/1']);
end
