function st = rde_vehicle_init(P)
%RDE_VEHICLE_INIT  State of the vehicle model (rde_vehicle_step).
st.M  = P.veh.M0;
st.vy = 0;
st.wy = P.veh.w0(2);
st.t  = 0;
end
