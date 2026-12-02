function [drv, avx, cont_ok] = rde_pdu_step(ctrl, tm, op, fa, P, F)
%RDE_PDU_STEP  DES power distribution unit (Kawasaki 2022 Fig. 4): actuator power relay, valve
%   drivers, igniter firing path and igniter continuity check.
%
%   ctrl = CPU outputs (one controller step late, driver latency):
%          [vcmd(7) ignA_req ignB_req sid abort burn_window act_request]
%   tm   = rocket timer [arm_permission trigger pyroA pyroB]
%   op   = operator [arm fire abort manual man_cmd(7) estop ign_mode]
%   F    = fault settings (igniter open circuit: F.ign_open_A / F.ign_open_B)
%
%   Actuator power relay: closed when the CPU requests power and the arming permission (or
%   manual mode on the ground) is present, and the emergency stop is not pressed. With the relay
%   open the solenoids RSa/RSb drop out (pneumatic valves close) and the motor valves stop.
%   Igniters:
%     ign_mode 0 (paper): the rocket system's pyro power supply fires them at the timer's times;
%                         the MCU requests are ignored
%     ign_mode 1 (MCU):   the PDU fires an igniter pair when the CPU requests it, the arm key is on,
%                         the continuity check passed and the emergency stop is not pressed
%   Continuity: a pair with an open bridgewire fails the check and cannot fire.
%   drv = effective commands [vcmd(7) ignA ignB sid abort burn_window act_power] (same layout)
%   avx = [arm_perm trigger pyroA pyroB cont_ok estop ign_mode relay ignA_req ignB_req]
arm = op(1) > 0.5; manual = op(4) > 0.5; estop = op(12) > 0.5; mode = op(13);
openA = fa > 0.5 && F.enabled > 0.5 && F.ign_open_A > 0.5;
openB = fa > 0.5 && F.enabled > 0.5 && F.ign_open_B > 0.5;
cont_ok = double(~openA && ~openB);
relay = ctrl(13) > 0.5 && (tm(1) > 0.5 || manual) && ~estop;
vcmd = ctrl(1:7) * double(relay);
if mode < 0.5
    iA = tm(3) > 0.5 && tm(1) > 0.5;
    iB = tm(4) > 0.5 && tm(1) > 0.5;
else
    iA = ctrl(8) > 0.5 && arm && ~estop && cont_ok > 0.5;
    iB = ctrl(9) > 0.5 && arm && ~estop && cont_ok > 0.5;
end
iA = iA && ~openA; iB = iB && ~openB;
drv = [vcmd; double(iA); double(iB); ctrl(10); ctrl(11); ctrl(12); double(relay)];
avx = [tm(1); tm(2); tm(3); tm(4); cont_ok; double(estop); mode; double(relay); ctrl(8); ctrl(9)];
end
