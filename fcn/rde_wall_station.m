function [dTw, dTC, T_tc] = rde_wall_station(Tw, TC, q, P)
%RDE_WALL_STATION  1-D radial conduction through the C/C liner and copper housing at one axial
%   station, heat flux q on the inner surface, adiabatic outside; and the wall thermocouple
%   (1 mm deep) as a first-order lag. [G23 Sec. III.B, G19 material data; k_cc, tau_TC fitted]
W = P.wall;
n = W.n;
flux = zeros(n+1,1);
flux(1) = q * W.edges(1);
for i = 1:n-1
    kk = 2 / (1/W.k(i) + 1/W.k(i+1));
    flux(i+1) = kk * W.edges(i+1) * (Tw(i) - Tw(i+1)) / (W.r(i+1) - W.r(i));
end
flux(n+1) = 0;
dTw = zeros(n,1);
for i = 1:n
    dTw(i) = (flux(i) - flux(i+1)) / (W.rc(i) * W.vol(i));
end
r = W.r_tc;
if r <= W.r(1)
    T_tc = Tw(1);
else
    i = 1;
    while i < W.n-1 && W.r(i+1) < r, i = i + 1; end
    t = (r - W.r(i)) / (W.r(i+1) - W.r(i));
    T_tc = (1-t)*Tw(i) + t*Tw(i+1);
end
dTC = (T_tc - TC) / P.tau_TC;
end
