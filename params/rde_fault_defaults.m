function F = rde_fault_defaults()
%RDE_FAULT_DEFAULTS  Fault-injection settings (all inactive).
%
%   Faults become active at simulation time F.t_fault when F.enabled == 1.
%   valve_mode per valve [F2a F2b O2a O2b RFa RFb ROa ROb]:
%       0 normal, 1 stuck closed, 2 stuck open, 3 frozen at current position
F.enabled          = 0;
F.t_fault          = 0;
F.valve_mode       = zeros(1,8);
F.ign_fail_A       = 0;      % igniter pair A does not fire
F.ign_fail_B       = 0;      % igniter pair B does not fire
F.p_act_fail       = 0;      % >0: N2 regulator output drops to this pressure [Pa]
F.throat_area_mult = 1;      % <1: throat blockage
F.heatflux_mult    = 1;      % >1: increased wall heat flux
F.inj_area_mult    = 1;      % >1: injector erosion (both propellants)
F.ign_open_A       = 0;      % igniter pair A bridgewire open (fails the continuity check, cannot fire)
F.ign_open_B       = 0;      % igniter pair B bridgewire open
F.sensor_pc_mode   = 0;      % chamber pressure sensor: 0 ok, 1 stuck at zero, 2 drift +0.05 MPa/s, 3 frozen
F.expect_abort     = 0;      % used by the test suite only
end
