function st = rde_imu_init(P)
%RDE_IMU_INIT  State of the IMU model (rde_imu_step).
st.acc = zeros(6,1);
st.cnt = 0;
st.out = zeros(6,1);
st.init = 0;
st.rng = rde_rng_init(P.ch.seed + 505, 12);
end
