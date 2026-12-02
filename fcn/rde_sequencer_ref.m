function [o, st] = rde_sequencer_ref(t, op, meas, abort_code, st, SEQ, L, Ts, cont_ok)
%RDE_SEQUENCER_REF  MATLAB reference implementation of the Stateflow sequencer.
%   Used by rde_simulate_ref for back-to-back testing against the Simulink/Stateflow model.
%   It implements exactly the chart built in build_rde_testbed.m.
%
%   op   = [arm fire abort_op manual man_cmd(7) estop ign_mode];  cont_ok = PDU igniter continuity
%   meas = DAQ channels (rde_signal_names('meas'))
%   o    = struct(vcmd(7), ignA, ignB, sid, abort, burn_window, act, tb)
%
%   State ids: 0 SAFE 1 MANUAL 2 ARMED 3 PRECHARGE 4 OX_OPEN 5 FUEL_OPEN 6 IGN_A/WAIT_A
%              7 IGN_B/BURN 8 SHUTDOWN 9 ABORT 10 VENT 11 COMPLETE
%   Abort codes: 1 no light / flame-out, 2 overpressure, 3 backflow margin, 4 wall temp,
%                5 actuation pressure, 6 pc sensor, 7 operator abort, 8 arming removed,
%                9 emergency stop, 10 igniter continuity (MCU ignition mode)
arm = op(1) > 0.5; fire = op(2) > 0.5; abop = op(3) > 0.5; man = op(4) > 0.5;
estop = op(12) > 0.5; mcu = op(13) > 0.5;
if nargin < 9, cont_ok = 1; end
pc = meas(8); pact = meas(12);
if isempty(st) || ~isfield(st,'s')
    st.s = 'SAFE'; st.te = t; st.tb = 0; st.abort = 0;
    st.v = zeros(7,1); st.iA = 0; st.iB = 0; st.bw = 0; st.act = 0;
end
el = t - st.te + 1e-9;          % time in current (leaf) state
tol = 0;
run_states = {'PRECHARGE','OX_OPEN','FUEL_OPEN','IGN_A','WAIT_A','IGN_B','BURN'};
nxt = '';
code = 0;
% ---- superstate RUN exits (highest priority) ----
if any(strcmp(st.s, run_states))
    if estop,             nxt = 'ABORT'; code = 9;
    elseif abop,          nxt = 'ABORT'; code = 7;
    elseif abort_code > 0, nxt = 'ABORT'; code = abort_code;
    elseif ~arm,           nxt = 'ABORT'; code = 8;
    end
end
if isempty(nxt)
    switch st.s
        case 'SAFE'
            if man && ~arm, nxt = 'MANUAL'; elseif arm, nxt = 'ARMED'; end
        case 'MANUAL'
            if ~man, nxt = 'SAFE'; end
        case 'ARMED'
            if estop, nxt = 'ABORT'; code = 9;
            elseif ~arm, nxt = 'SAFE';
            elseif fire && mcu && cont_ok < 0.5, nxt = 'ABORT'; code = 10;
            elseif fire && pact >= L.p_act_min, nxt = 'PRECHARGE';
            elseif fire, nxt = 'ABORT'; code = 5;
            end
        case 'PRECHARGE'
            if el >= SEQ.t_ox - SEQ.t_pneu - tol, nxt = 'OX_OPEN'; end
        case 'OX_OPEN'
            if el >= SEQ.t_fuel - SEQ.t_ox - tol, nxt = 'FUEL_OPEN'; end
        case 'FUEL_OPEN'
            if el >= SEQ.t_ignA - SEQ.t_fuel - tol, nxt = 'IGN_A'; end
        case 'IGN_A'
            if el >= SEQ.t_pulse - tol, nxt = 'WAIT_A'; end
        case 'WAIT_A'
            if el >= SEQ.dt_ignB - SEQ.t_pulse - tol, nxt = 'IGN_B'; end
        case 'IGN_B'
            if el >= SEQ.t_pulse - tol, nxt = 'BURN'; end
        case 'BURN'
            if pc < L.pc_light && el >= L.t_light - SEQ.dt_ignB - SEQ.t_pulse - tol
                nxt = 'ABORT'; code = 1;
            elseif el >= SEQ.t_burn - SEQ.dt_ignB - SEQ.t_pulse - tol
                nxt = 'SHUTDOWN';
            end
        case 'SHUTDOWN'
            if el >= SEQ.t_vent_delay - tol, nxt = 'VENT'; end
        case 'VENT'
            if el >= SEQ.t_vent - tol, nxt = 'COMPLETE'; end
        case 'COMPLETE'
            if ~arm, nxt = 'SAFE'; end
        case 'ABORT'
            if ~arm && ~abop && ~estop, nxt = 'SAFE'; end
    end
end
if ~isempty(nxt)
    st.s = nxt; st.te = t;
    switch nxt          % entry actions
        case 'SAFE',      st.v(:) = 0; st.iA = 0; st.iB = 0; st.bw = 0; st.act = 0; st.abort = 0; st.tb = 0;
        case 'MANUAL',    st.act = 1;
        case 'ARMED',     st.v(:) = 0; st.act = 1;
        case 'PRECHARGE', st.v(1:2) = 1;
        case 'OX_OPEN',   st.v(5:6) = 1;
        case 'FUEL_OPEN', st.v(3:4) = 1;
        case 'IGN_A',     st.iA = 1; st.bw = 1; st.tb = 0;
        case 'WAIT_A',    st.iA = 0;
        case 'IGN_B',     st.iB = 1;
        case 'BURN',      st.iB = 0;
        case 'SHUTDOWN',  st.v(1:6) = 0; st.iA = 0; st.iB = 0; st.bw = 0;
        case 'VENT',      st.v(7) = 1;
        case 'COMPLETE',  st.v(7) = 0;
        case 'ABORT',     st.v(:) = 0; st.iA = 0; st.iB = 0; st.bw = 0; st.act = 1; st.abort = code;
    end
end
% during actions
if strcmp(st.s,'MANUAL'), st.v = op(5:11); st.v = st.v(:); end
if st.bw > 0.5, st.tb = st.tb + Ts; end
ids = {'SAFE',0;'MANUAL',1;'ARMED',2;'PRECHARGE',3;'OX_OPEN',4;'FUEL_OPEN',5;'IGN_A',6;'WAIT_A',6;
       'IGN_B',7;'BURN',7;'SHUTDOWN',8;'ABORT',9;'VENT',10;'COMPLETE',11};
sid = ids{strcmp(ids(:,1), st.s), 2};
o.vcmd = st.v; o.ignA = st.iA; o.ignB = st.iB; o.sid = sid; o.abort = st.abort;
o.burn_window = st.bw; o.act = st.act; o.tb = st.tb;
end
