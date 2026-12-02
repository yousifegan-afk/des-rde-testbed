function [names, units, desc] = rde_signal_names(group)
%RDE_SIGNAL_NAMES  Names and units of the logged signal vectors.
%   group: 'phys' (plant truth, y), 'meas' (14 low-speed DAQ channels), 'imu', 'smt' (SMT telemetry
%          stream = meas + imu + frame + flag), 'veh' (vehicle truth), 'ctrl' (controller),
%          'comb' (combustion state), 'u' (plant input vector)
switch group
    case 'phys'
        L = {
        'p_tank_f','Pa','CH4 tank pressure (true, in tank)'
        'p_tank_o','Pa','O2 tank pressure (true, in tank)'
        'pt_f','Pa','CH4 line pressure at sensor p_t,f (tank minus line loss)'
        'pt_o','Pa','O2 line pressure at sensor p_t,o'
        'Tt_f','K','CH4 gas temperature'
        'Tt_o','K','O2 gas temperature'
        'mdot_f','kg/s','CH4 mass flow (RFO orifice, Eq. 2)'
        'mdot_o','kg/s','O2 mass flow (ROO orifice, Eq. 2)'
        'mdot_t','kg/s','total mass flow'
        'phi','-','equivalence ratio'
        'pple_f1','Pa','fuel outer plenum pressure'
        'pple_f2','Pa','fuel inner plenum pressure'
        'pple_o','Pa','oxidiser plenum pressure'
        'pc','Pa','combustor pressure p_c,rde (z = 5 mm tap)'
        'pth','Pa','throat tap pressure p_th,rde (z = 66 mm)'
        'F','N','axial thrust'
        'Isp','s','specific impulse'
        'CF','-','thrust coefficient'
        'sep','-','nozzle flow separated (1) / attached (0)'
        'q_c','W/m2','wall heat flux, chamber (z = 10 mm)'
        'q_th','W/m2','wall heat flux, throat (z = 66 mm)'
        'Tw_surf_c','K','chamber wall surface temperature'
        'Tc','K','chamber wall thermocouple T_c,rde (incl. TC lag)'
        'Tth','K','throat wall thermocouple T_th,rde (incl. TC lag)'
        'p_act','Pa','N2 actuation pressure after NRG regulator'
        'x_fuel','-','effective fuel valve opening (F2 pair x RF pair)'
        'x_ox','-','effective oxidiser valve opening (O2 pair x RO pair)'
        'x_F2a','-','valve F2a position'
        'x_F2b','-','valve F2b position'
        'x_O2a','-','valve O2a position'
        'x_O2b','-','valve O2b position'
        'x_RFa','-','valve RFa position'
        'x_RFb','-','valve RFb position'
        'x_ROa','-','valve ROa position'
        'x_ROb','-','valve ROb position'
        'G','kg/m2/s','channel mass flux'
        'T_ad','K','adiabatic flame temperature'
        'gamma','-','frozen specific-heat ratio (chamber)'
        'cstar','m/s','effective characteristic velocity'
        'p_N2','Pa','N2 tank pressure'
        'pb','Pa','back pressure'};
    case 'meas'
        L = {
        'pt_f','Pa','p_t,f  CH4 tank line (Keller PAA-21Y)'
        'pt_o','Pa','p_t,o  O2 tank line (Keller PAA-21Y)'
        'Tt_f','K','T_t,f  CH4 line thermocouple'
        'Tt_o','K','T_t,o  O2 line thermocouple'
        'pple_f1','Pa','p_ple,f1 fuel outer plenum'
        'pple_f2','Pa','p_ple,f2 fuel inner plenum'
        'pple_o','Pa','p_ple,o oxidiser plenum'
        'pc','Pa','p_c,rde combustor (z = 5 mm)'
        'pth','Pa','p_th,rde throat (z = 66 mm)'
        'Tc','K','T_c,rde wall TC (z = 10 mm)'
        'Tth','K','T_th,rde wall TC (z = 66 mm)'
        'p_act','Pa','p_rg,n N2 regulator outlet'
        'pt_n','Pa','p_t,n N2 tank pressure'
        'Tt_n','K','T_t,n N2 tank temperature'};
    case 'imu'
        L = {
        'ax','m/s2','IMU specific force, xs'
        'ay','m/s2','IMU specific force, ys (rocket forward)'
        'az','m/s2','IMU specific force, zs'
        'wx','rad/s','IMU angular velocity, xs'
        'wy','rad/s','IMU angular velocity, ys (spin)'
        'wz','rad/s','IMU angular velocity, zs'};
    case 'smt'
        [n1,u1,d1] = rde_signal_names('meas'); [n2,u2,d2] = rde_signal_names('imu');
        names = [n1 n2 {'frame','imu_new'}]; units = [u1 u2 {'-','-'}];
        desc = [d1 d2 {'SMT frame counter','1 when the IMU word was refreshed (10 Hz)'}];
        return
    case 'veh'
        L = {
        'aCG_x','m/s2','CG specific force, xs (truth)'
        'aCG_y','m/s2','CG specific force, ys (truth)'
        'aCG_z','m/s2','CG specific force, zs (truth)'
        'w_x','rad/s','angular velocity xs (truth)'
        'w_y','rad/s','angular velocity ys (truth)'
        'w_z','rad/s','angular velocity zs (truth)'
        'dw_x','rad/s2','angular acceleration xs'
        'dw_y','rad/s2','angular acceleration ys'
        'dw_z','rad/s2','angular acceleration zs'
        'v_y','m/s','velocity change along ys (truth)'
        'M','kg','vehicle mass'
        'tau','N m','roll torque from exhaust swirl'
        'F','N','RDE thrust'};
    case 'ctrl'
        L = {
        'cmd_RSa','-','solenoid RSa (drives RFa + ROa)'
        'cmd_RSb','-','solenoid RSb (drives RFb + ROb)'
        'cmd_F2a','-','motor valve F2a'
        'cmd_F2b','-','motor valve F2b'
        'cmd_O2a','-','motor valve O2a'
        'cmd_O2b','-','motor valve O2b'
        'cmd_NRF','-','N2 vent valve NRF'
        'ignA','-','igniter pair A fire command'
        'ignB','-','igniter pair B fire command'
        'state','-','sequencer state id (see README)'
        'abort','-','abort code (0 none)'
        'burn_window','-','1 while combustion is expected'
        'act_power','-','actuator power (arming permission)'};
    case 'comb'
        L = {
        'burn','-','combustion active'
        'N_waves','-','number of detonation waves'
        'v_det','m/s','detonation propagation velocity'
        'f_det','Hz','detonation frequency N*v/(2*pi*r_c)'
        'direction','-','+1 = +omega_y (rocket spin direction), -1 opposite'};
    case 'u'
        L = {
        'cmd_RSa','-','' ; 'cmd_RSb','-','' ; 'cmd_F2a','-','' ; 'cmd_F2b','-','' ;
        'cmd_O2a','-','' ; 'cmd_O2b','-','' ; 'cmd_NRF','-','' ; 'act_power','-','' ;
        'burn','-','' ; 'fault_active','-',''};
    otherwise
        error('unknown group');
end
names = L(:,1)'; units = L(:,2)'; desc = L(:,3)';
end
