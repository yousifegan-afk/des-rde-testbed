function [imu, st] = rde_imu_step(veh, st, P)
%RDE_IMU_STEP  Onboard IMU (Xsens MTi-630) at its 10 Hz output rate  [G23 Sec. II, III.D].
%   The sensor sits at r = (-74.1, -543, -98.64) mm from the CG, so it measures the CG specific
%   force plus the rotational terms of Goto 2023 Eq. 6:  a_s = a_CG + dw x r + w x (w x r),
%   plus bias and white noise (datasheet noise densities). Internally sampled at 819.2 Hz and
%   averaged to 10 Hz. imu = [ax ay az wx wy wz new_sample_flag] in the IMU (body) axes.
%   veh = [a_CG(3) w(3) dw(3) v_y M tau F] from rde_vehicle_step.
a = veh(1:3); w = veh(4:6); dw = veh(7:9); r = P.imu.r;
as = a + cross(dw, r) + cross(w, cross(w, r));
[g, st.rng] = rde_rng(st.rng, 'n');
fsn = sqrt(0.5 / P.Ts_daq);                    % white-noise rms per sample = density * sqrt(fs/2)
if P.ch.realistic > 0.5
    as = as + P.imu.acc_bias + P.imu.acc_nd * fsn * g(1:3);
    ws = w + P.imu.gyr_bias + P.imu.gyr_nd * fsn * g(4:6);
else
    ws = w;
end
if st.init < 0.5
    st.out = [as; ws]; st.init = 1;
end
st.acc = st.acc + [as; ws];
st.cnt = st.cnt + 1;
flag = 0;
if st.cnt >= P.imu.n_avg
    st.out = st.acc / st.cnt;
    st.acc(:) = 0; st.cnt = 0; flag = 1;
end
imu = [st.out; flag];
end
