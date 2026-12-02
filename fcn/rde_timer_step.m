function [tm, st] = rde_timer_step(op, t, st, P)
%RDE_TIMER_STEP  Rocket timer and pyrotechnic power supply (S-520 common instruments,
%   Kawasaki 2022 Fig. 4; on the ground the test-stand GSE plays this role).
%   The RDE "is ignited by pyrotechnic ignitors based on commands from the rocket system"
%   (Kawasaki 2022 Sec. III.E). The timer gives the DES arming permission, triggers the MCU
%   sequence, and fires the two igniter pairs at the planned times after the trigger
%   (pair B 1.0 s after pair A, Goto 2023 Sec. II). The MCU cannot inhibit these shots.
%   op = operator vector [arm fire abort manual man_cmd(7) estop ign_mode]
%   tm = [arm_permission trigger pyroA pyroB]   (pyro outputs: firing current present)
%   st = struct('t_trig', -1)
arm = op(1) > 0.5; fire = op(2) > 0.5;
if fire && arm && st.t_trig < 0
    st.t_trig = t;
end
pA = 0; pB = 0;
if st.t_trig >= 0 && arm
    d = t - st.t_trig - P.av.t_ignA;
    pA = double(d >= -1e-9 && d < P.av.t_pulse - 1e-9);
    d = d - P.av.dt_ignB;
    pB = double(d >= -1e-9 && d < P.av.t_pulse - 1e-9);
end
tm = [double(arm); double(fire && arm); pA; pB];
end
