function m = rde_nozzle_flow(p0, pb, T0, R, g, A)
%RDE_NOZZLE_FLOW  Mass flow through a convergent passage from stagnation p0 to back pressure pb
%   (choked or subsonic). Used for the injectors and the cold-flow throat.
if p0 <= pb, m = 0; return; end
pr = pb / p0;
crit = (2/(g+1))^(g/(g-1));
if pr <= crit
    m = A * p0 * sqrt(g*(2/(g+1))^((g+1)/(g-1))) / sqrt(R*T0);
else
    m = A * p0 / sqrt(R*T0) * sqrt(max(2*g/(g-1)*(pr^(2/g) - pr^((g+1)/g)), 0));
end
end
