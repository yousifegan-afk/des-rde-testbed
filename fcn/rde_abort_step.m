function [code, st] = rde_abort_step(meas, burn_window, t_burn, sid, st, L)
%RDE_ABORT_STEP  Abort monitor (controller rate). Returns the first limit that trips.
%   code: 0 none, 2 chamber overpressure, 3 injector backflow margin lost,
%         4 wall over-temperature, 5 actuation pressure low, 6 chamber sensor out of range
%   (code 1, no light / flame-out, is detected inside the sequencer chart)
%   A limit must be exceeded for L.n_persist consecutive samples before it trips.
pc = meas(8); pf = 0.5*(meas(5)+meas(6)); po = meas(7);
Tw = max(meas(10), meas(11)); pact = meas(12);
running = sid >= 3 && sid <= 7;            % PRECHARGE .. BURN
trip = zeros(6,1);
if burn_window > 0.5
    trip(2) = pc > L.pc_max;
    if t_burn > L.t_arm_ratio && pc > L.pc_light
        trip(3) = (pf/pc < L.ple_ratio_min) || (po/pc < L.ple_ratio_min);
    end
    trip(6) = pc < 0 || pc > 0.99e6;
end
trip(4) = Tw > L.Tw_max;
if running
    trip(5) = pact < L.p_act_min;
end
code = 0;
for k = 2:6
    if trip(k) > 0.5
        st.cnt(k) = st.cnt(k) + 1;
    else
        st.cnt(k) = 0;
    end
    if code == 0 && st.cnt(k) >= L.n_persist
        code = k;
    end
end
end
