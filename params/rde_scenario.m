function S = rde_scenario(name)
%RDE_SCENARIO  Test scenarios for the DES-RDE testbed.
%
%   S = rde_scenario('ground')   default: DES ground firing test (Goto et al. 2023, Fig. 9b)
%
%   Available scenarios
%     'ground'            nominal ground firing, 1 atm back pressure (primary validation case)
%     'flight'            S-520-31 flight conditions, 0.1 Pa back pressure (thrust validation)
%     'coldflow'          ground sequence with igniters inhibited (propellant cold flow only)
%     'fault_nolight'     both igniter pairs fail -> no-light abort
%     'fault_stuckA'      string A pneumatic valves (RFa, ROa) stuck closed -> string B carries the run
%     'fault_n2low'       N2 regulator fails low mid-burn -> pneumatic valves close, actuation abort
%     'fault_overpressure' throat partially blocked mid-burn -> chamber overpressure abort
%     'fault_walltemp'    wall heat flux doubles -> wall over-temperature abort
%     'fault_injector'    injector erosion (area x2.5) -> backflow-margin abort
%     'fault_pcsensor'    chamber pressure transducer fails to zero -> sensor/no-light logic response
%     'ground_mcu'        nominal ground firing with the MCU firing the igniters (hardware option)
%     'fault_estop'       emergency stop pressed 2 s into the burn
%     'fault_ignopen'     igniter pair A open circuit, paper ignition path (rocket timer fires)
%     'fault_ignopen_mcu' igniter pair A open circuit, MCU ignition path (continuity check)
%     'interactive'       no scripted commands; operate from the panel with real-time pacing
%
%   All times are seconds. The sequence timeline is relative to the FIRE command.
%   Values marked [paper] are taken from the S-520-31 papers; [fit] were calibrated
%   to the Fig. 9b ground traces; [assumed] are engineering assumptions (see README).

if nargin < 1, name = 'ground'; end

% ---------------- common defaults (ground test, Goto et al. 2023) -------------------
S.name        = name;
S.description = 'DES-RDE ground firing test at sea level (Shiraoi), Goto et al. 2023 Fig. 9b';
S.pb          = 101325;     % [Pa] back pressure (sea level)
S.T_amb       = 290;        % [K]  ambient / tank wall temperature   [paper, Table 1 ground]
S.p_f0        = 12.58e6;    % [Pa] CH4 tank initial pressure        [paper, Table 1 ground]
S.T_f0        = 290;        % [K]                                   [paper, Table 1 ground]
S.p_o0        = 11.23e6;    % [Pa] O2 tank initial pressure         [paper, Table 1 ground]
S.T_o0        = 290;        % [K]                                   [paper, Table 1 ground]
S.p_n0        = 13.3e6;     % [Pa] N2 actuation tank                [paper, flight fill value]
S.Cm_f        = 0.92;       % [-]  CH4 orifice correction factor     [paper, Table 1 ground]
S.Cm_o        = 0.82;       % [-]  O2 orifice correction factor      [paper, Table 1 ground]

% ---------------- sequence timeline (relative to FIRE) -------------------------------
% Reconstructed from the Fig. 9b ground traces: O2 flow starts 1.54 s and CH4 flow
% 1.12 s before ignition; ignition pair B fires 1.0 s after pair A; propellant valves
% close 6.06 s after ignition (valve-open durations 7.67 s / 7.32 s match Table 1).
S.seq.t_pneu   = 0.00;   % RSa/RSb energised -> pneumatic run valves RF/RO open   [assumed]
S.seq.t_ox     = 0.41;   % O2a/O2b motor valves commanded open                    [fit]
S.seq.t_fuel   = 0.83;   % F2a/F2b motor valves commanded open                    [fit]
S.seq.t_ignA   = 2.00;   % ignition pair A (2 pyrotechnic fuses)                  [paper-derived]
S.seq.dt_ignB  = 1.00;   % pair B fires 1.0 s after pair A                        [paper]
S.seq.t_burn   = 6.00;   % ignition -> RS de-energised; pc drops ~0.05 s later (6.06 s, Fig. 9b)   [paper/fit]
S.seq.t_pulse  = 0.05;   % igniter firing pulse length                            [assumed]
S.seq.t_vent_delay = 2.0;% delay from shutdown to N2 vent (NRF) opening           [assumed]
S.seq.t_vent   = 3.0;    % NRF open duration                                      [assumed]

% ---------------- operator commands (scripted) ----------------------------------------
% columns: time, ARM, FIRE, ABORT, MANUAL, manual valve cmds [RSa RSb F2a F2b O2a O2b NRF]
S.t_arm    = 0.5;
S.t_fire   = 1.0;
S.t_stop   = 16.0;       % simulation stop time [s]
S.cmd      = local_cmd(S.t_arm, S.t_fire, S.t_stop);

% ---------------- faults (inactive by default) ----------------------------------------
S.fault = rde_fault_defaults();

% ---------------- sensors ----------------------------------------------------------
S.sensors_realistic = 1;   % 1 = noise, lag, quantisation, static error; 0 = ideal sensors
S.seed              = 1;   % noise seed (repeatable runs)

% ---------------- ignition authority (Phase 4) --------------------------------------
% 0 = paper: rocket timer / GSE fires the igniters through the pyro power supply   [K22, G23]
% 1 = MCU fires them through the PDU (arm key, continuity check, emergency stop)    [hardware option]
S.ign_mode = 0;

% ---------------- interactive / pacing ---------------------------------------------
S.realtime = 0;            % 1 = pace simulation to wall-clock time (operator panel use)

switch lower(name)
    case 'ground'
        % defaults above

    case 'flight'
        S.description = 'S-520-31 flight conditions, 0.1 Pa back pressure, Goto et al. 2023 Fig. 9a';
        S.pb    = 0.1;                         % [paper] ambient at ~170 km
        S.T_amb = 297;
        S.p_f0  = 13.50e6; S.T_f0 = 298;       % [paper, Table 1 flight]
        S.p_o0  = 11.57e6; S.T_o0 = 297;
        S.Cm_f  = 0.86;    S.Cm_o = 0.75;      % [paper, Table 1 flight]
        % Fig. 9a: O2 flow starts 1.66 s and CH4 1.15 s before ignition; burn 6.05 s
        S.seq.t_ox   = 0.27;
        S.seq.t_fuel = 0.78;
        S.seq.t_burn = 5.99;

    case 'coldflow'
        S.description = 'Ground sequence with both igniter pairs inhibited (propellant cold flow)';
        S.fault.enabled   = 1; S.fault.t_fault = 0;
        S.fault.ign_fail_A = 1; S.fault.ign_fail_B = 1;
        S.fault.expect_abort = 1;   % no-light logic will close the valves

    case 'fault_nolight'
        S.description = 'Both igniter pairs fail: sequencer must detect no light and close the valves';
        S.fault.enabled   = 1; S.fault.t_fault = 0;
        S.fault.ign_fail_A = 1; S.fault.ign_fail_B = 1;
        S.fault.expect_abort = 1;

    case 'fault_stucka'
        S.description = 'Pneumatic valves RFa and ROa stuck closed: redundant string B must carry the run';
        S.fault.enabled = 1; S.fault.t_fault = 0;
        S.fault.valve_mode(5) = 1;   % RFa stuck closed
        S.fault.valve_mode(7) = 1;   % ROa stuck closed

    case 'fault_n2low'
        S.description = 'N2 regulator fails low 3 s into the burn';
        S.fault.enabled = 1; S.fault.t_fault = S.t_fire + S.seq.t_ignA + 3.0;
        S.fault.p_act_fail = 0.20e6;
        S.fault.expect_abort = 1;

    case 'fault_overpressure'
        S.description = 'Throat area drops 50 % 2 s into the burn (debris/erosion) -> overpressure';
        S.fault.enabled = 1; S.fault.t_fault = S.t_fire + S.seq.t_ignA + 2.0;
        S.fault.throat_area_mult = 0.50;
        S.fault.expect_abort = 1;

    case 'fault_walltemp'
        S.description = 'Wall heat flux doubles from ignition (injector damage) -> wall over-temperature';
        S.fault.enabled = 1; S.fault.t_fault = S.t_fire + S.seq.t_ignA;
        S.fault.heatflux_mult = 2.2;
        S.fault.expect_abort = 1;

    case 'fault_injector'
        S.description = 'Injector area x2.5 (erosion) 1.5 s into burn -> plenum/chamber margin lost';
        S.fault.enabled = 1; S.fault.t_fault = S.t_fire + S.seq.t_ignA + 1.5;
        S.fault.inj_area_mult = 2.5;
        S.fault.expect_abort = 1;

    case 'fault_pcsensor'
        S.description = 'Chamber pressure transducer fails to zero 2 s into the burn';
        S.fault.enabled = 1; S.fault.t_fault = S.t_fire + S.seq.t_ignA + 2.0;
        S.fault.sensor_pc_mode = 1;     % 1 = output stuck at zero
        S.fault.expect_abort = 1;       % flame-out logic cannot distinguish -> safe shutdown

    case 'ground_mcu'
        S.description = 'Ground firing, igniters fired by the MCU through the PDU (hardware option)';
        S.ign_mode = 1;

    case 'fault_estop'
        S.description = 'Emergency stop pressed 2 s into the burn: relay drops, valves close, abort 9';
        te = S.t_fire + S.seq.t_ignA + 2.0;
        S.cmd = local_estop(S.cmd, te);
        S.fault.expect_abort = 1;

    case 'fault_ignopen'
        S.description = 'Igniter pair A open circuit; rocket timer path: pair B lights the engine 1 s late';
        S.fault.enabled = 1; S.fault.t_fault = 0; S.fault.ign_open_A = 1;

    case 'fault_ignopen_mcu'
        S.description = 'Igniter pair A open circuit; MCU path: continuity check fails at FIRE, abort 10';
        S.ign_mode = 1;
        S.fault.enabled = 1; S.fault.t_fault = 0; S.fault.ign_open_A = 1;
        S.fault.expect_abort = 1;

    case 'interactive'
        S.description = 'Operator-panel run: no scripted commands, real-time pacing';
        S.cmd      = [0 zeros(1,12)];
        S.t_stop   = inf;
        S.realtime = 1;

    otherwise
        error('rde_scenario:unknown','Unknown scenario "%s".', name);
end
end

% ------------------------------------------------------------------------------------
function cmd = local_cmd(t_arm, t_fire, t_stop)
% Operator command table [t ARM FIRE ABORT MANUAL RSa RSb F2a F2b O2a O2b NRF ESTOP].
% FIRE is a 0.2 s pulse. ARM stays on until 2 s before the end of the run.
t_off = max(t_stop - 1.0, t_fire + 1);
cmd = [0          0 0 0 0 zeros(1,8);
       t_arm      1 0 0 0 zeros(1,8);
       t_fire     1 1 0 0 zeros(1,8);
       t_fire+0.2 1 0 0 0 zeros(1,8);
       t_off      0 0 0 0 zeros(1,8)];
end

function cmd = local_estop(cmd, te)
% press the emergency stop at te and keep it pressed (column 13)
k = find(cmd(:,1) <= te, 1, 'last');
row = cmd(k,:); row(1) = te; row(13) = 1;
cmd = [cmd(1:k,:); row; cmd(k+1:end,:)];
cmd(cmd(:,1) > te, 13) = 1;
end
