function [veh, st] = rde_vehicle_step(y, c, st, P)
%RDE_VEHICLE_STEP  Free-flying DES payload section (flight) or fixed test stand (ground).
%   Flight [G23 Sec. III.D]: in vacuum, micro-g; the only force is the RDE thrust along +ys and the
%   only roll torque is the exhaust swirl:
%     M dv/dt = F,  Iy dwy/dt = swirl * r_c * F * sgn,  M decreases with the propellant flow.
%   sgn = +1 (spin-up direction, P.veh.torque_follows_wave = 0, default), or the detonation
%   propagation direction (= 1, Sawada 2021): with the model's 3 -> 2 wave switch at ~3 s that
%   choice nearly cancels the spin-up, which the flight did not show (see docs/calibration.md).
%   A small coning motion (P.veh.nut, at the spin rate) exercises the rotational terms of Eq. 6.
%   Ground: the stand reacts the thrust; the IMU sees 1 g along +zs (stand assumed horizontal).
%   veh = [a_CG(3) w(3) dw(3) v_y M tau F]   (a_CG = specific force at the CG, body axes)
dt = P.Ts_daq;
F = y(16); mdot = y(9); dir = c(5);
veh = zeros(13,1);
if P.veh.flight > 0.5
    sgn = double(c(1) > 0.5);
    if P.veh.torque_follows_wave > 0.5, sgn = dir; end
    tau = P.veh.swirl * P.r_c * F * sgn;
    ay = F / st.M;
    wy = st.wy; ph = wy * st.t;
    w  = [P.veh.nut*cos(ph); wy; P.veh.nut*sin(ph)];
    dw = [-P.veh.nut*wy*sin(ph); tau/P.veh.Iy; P.veh.nut*wy*cos(ph)];
    veh = [0; ay; 0; w; dw; st.vy; st.M; tau; F];
    st.vy = st.vy + ay*dt;
    st.wy = st.wy + tau/P.veh.Iy*dt;
    st.M  = st.M - mdot*dt;
else
    veh(3) = 9.80665;
    veh(11) = st.M;
    veh(13) = F;
end
st.t = st.t + dt;
end
