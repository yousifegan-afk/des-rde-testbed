function [V, P] = rde_model_vars(S)
%RDE_MODEL_VARS  All variables the Simulink model needs, as one struct (nothing goes to the base workspace).
%   [V, P] = rde_model_vars(S)   S from rde_scenario. Each field of V becomes a model-workspace variable.
if nargin < 1, S = rde_scenario('ground'); end
P = rde_params(S);
SEQ = S.seq; L = P.lim;
V = struct();
V.P        = P; V.P.fault = rde_fault_defaults();   % faults go in FLT (tunable): P is the same
V.FLT      = S.fault;                                %   for every ground-based scenario, no recompile
V.SCN      = S;
V.Ts_base  = P.Ts_base;
V.Ts_ctrl  = P.Ts_ctrl;
V.Ts_daq   = P.Ts_daq;
V.NX       = P.nx;
V.OP_CMD   = S.cmd;                       % [t ARM FIRE ABORT MANUAL RSa RSb F2a F2b O2a O2b NRF]
V.OP_MANCMD = zeros(1,7);                 % manual valve commands from the panel
V.IGN_MODE = S.ign_mode;                  % 0 rocket timer fires the igniters (paper), 1 MCU (hardware option)
% sequencer chart parameters (durations of each leaf state)
V.seq_dt_ox        = SEQ.t_ox   - SEQ.t_pneu;
V.seq_dt_fuel      = SEQ.t_fuel - SEQ.t_ox;
V.seq_dt_ign       = SEQ.t_ignA - SEQ.t_fuel;
V.seq_t_pulse      = SEQ.t_pulse;
V.seq_dt_B         = SEQ.dt_ignB - SEQ.t_pulse;
V.seq_t_burnrest   = SEQ.t_burn - SEQ.dt_ignB - SEQ.t_pulse;
V.seq_t_lchk       = L.t_light - SEQ.dt_ignB - SEQ.t_pulse;
V.seq_t_vent_delay = SEQ.t_vent_delay;
V.seq_t_vent       = SEQ.t_vent;
V.lim_pc_light     = L.pc_light;
V.lim_p_act_min    = L.p_act_min;
V.LIM              = L;
end
