function st = rde_port_init(P)
%RDE_PORT_INIT  State of the sensor-port stage (rde_port_step).
st.init = 0;
st.yp = zeros(41,1);
st.zi = zeros(2, P.ch.n);
end
