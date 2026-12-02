function [c, st] = rde_combustion_step(ignA, ignB, y, fa, st, P, F)
%RDE_COMBUSTION_STEP  Ignition latch and detonation-wave mode (discrete, controller rate).
%   [c, st] = rde_combustion_step(ignA, ignB, y, fault_active, st, P, F)
%   c  = [burn N_waves v_det f_det direction]
%   st = state struct (burn, N, prevA, prevB, usedA, usedB); initialise with st = rde_combustion_init()
%
%   Ignition: rising edge of an igniter command fires that pyrotechnic pair once (unless failed);
%   it lights the engine if both propellants are flowing. The engine flames out if either flow
%   drops below its minimum. Wave mode follows Goto 2023 Fig. 10: 3 waves (1463 m/s, +direction)
%   above the channel mass-flux threshold, 2 waves (1614 m/s, -direction) below it.
mf = y(7); mo = y(8); G = y(36);
flow_ok = mf > P.mf_min && mo > P.mo_min;
failA = fa && F.enabled > 0.5 && F.ign_fail_A > 0.5;
failB = fa && F.enabled > 0.5 && F.ign_fail_B > 0.5;
fireA = ignA > 0.5 && st.prevA < 0.5 && st.usedA < 0.5;
fireB = ignB > 0.5 && st.prevB < 0.5 && st.usedB < 0.5;
if fireA, st.usedA = 1; end
if fireB, st.usedB = 1; end
if st.burn < 0.5
    if flow_ok && ((fireA && ~failA) || (fireB && ~failB))
        st.burn = 1;
        if G > P.G_switch, st.N = 3; else, st.N = 2; end
    end
else
    if ~flow_ok
        st.burn = 0;
    end
end
if st.burn > 0.5
    if st.N == 3 && G < P.G_switch - P.G_hyst, st.N = 2; end
    if st.N == 2 && G > P.G_switch + P.G_hyst, st.N = 3; end
end
st.prevA = ignA; st.prevB = ignB;
if st.burn > 0.5
    if st.N >= 3, v = P.v_det3; d = 1; else, v = P.v_det2; d = -1; end
    c = [1; st.N; v; st.N*v/(2*pi*P.r_c); d];
else
    c = [0; 0; 0; 0; 0];
end
end
