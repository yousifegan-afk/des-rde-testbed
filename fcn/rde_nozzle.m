function [F, CF, sep, Isp] = rde_nozzle(pc, gam, A_th, mdot_t, burning, P)
%RDE_NOZZLE  Annular converging-diverging nozzle, expansion ratio 6.1.
%   Thrust coefficient from Goto 2023 Eqs. 7-8 with frozen gamma. At sea level the nozzle is
%   over-expanded: flow separates where the wall pressure falls below sep_ratio * pb
%   (Summerfield criterion, 0.35-0.40) and the separated part carries no thrust. [G23, Stark 2005]
F = 0; CF = 0; sep = 0; Isp = 0;
if burning > 0.5 || pc > 1.9*max(P.pb, 1)
    % burning, or cold propellant flow with a choked throat (in vacuum before ignition the cold
    % gas gives thrust too: Goto 2023 compares it with the cold-flow Isp, Eqs. 9-10)
    [F, CF, sep] = local_thrust(pc, P.pb, gam, A_th, P.eps_e, P.sep_ratio);
    F = max(F, 0);
    CF = F / (pc * A_th);          % delivered C_F (no spike when pc collapses at shutdown)
    Isp = F / (max(mdot_t, 1e-6) * 9.80665);
end
end

function [F, CF, sep] = local_thrust(pc, pb, g, A_th, eps_e, sep_ratio)
pe = pc * local_pe_ratio(eps_e, g);
eps = eps_e; sep = 0;
if pb > 1000 && pe < sep_ratio*pb
    pe  = sep_ratio * pb;
    eps = local_eps_from_pr(pe/pc, g);
    sep = 1;
end
t1 = 2*g*g/(g-1) * (2/(g+1))^((g+1)/(g-1)) * max(1 - (pe/pc)^((g-1)/g), 0);
CF = sqrt(t1) + (pe - pb)/pc * eps;
F  = CF * pc * A_th;
end

function r = local_pe_ratio(eps, g)
lo = 1.0001; hi = 20;
for k = 1:60
    M = 0.5*(lo+hi);
    f = (1/M)*((2/(g+1))*(1+(g-1)/2*M*M))^((g+1)/(2*(g-1)));
    if f < eps, lo = M; else, hi = M; end
end
M = 0.5*(lo+hi);
r = (1+(g-1)/2*M*M)^(-g/(g-1));
end

function e = local_eps_from_pr(pr, g)
M = sqrt(max(2/(g-1)*(pr^(-(g-1)/g) - 1), 1e-9));
e = (1/M)*((2/(g+1))*(1+(g-1)/2*M*M))^((g+1)/(2*(g-1)));
end
