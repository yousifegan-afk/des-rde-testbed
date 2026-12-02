function [mdot, ps] = rde_line_orifice(pt, rho, xv, Cm, A, g, R, T, k)
%RDE_LINE_ORIFICE  Tank tap, filter (FFL1/OFL1), lines and flow-control orifice (RFO/ROO).
%   Orifice: Goto 2023 Eq. 2, choked:  mdot = Cm * xv * ps * A * Psi(g) / sqrt(R T)
%   Line + filter loss between tank and the pressure tap:  ps = pt - k mdot^2 / rho
%   ps is the pressure the tank transducer (pt,f / pt,o) sees. xv: effective opening of the
%   valve train (motor pair in series with pneumatic pair).
a = xv * Cm * A * sqrt(g*(2/(g+1))^((g+1)/(g-1))) / sqrt(R*T);
if a <= 0
    mdot = 0; ps = pt; return
end
c = k * a * a / rho;
ps = 2*pt / (1 + sqrt(1 + 4*c*pt));      % root of c ps^2 + ps - pt = 0, stable as c -> 0
mdot = a * ps;
end
