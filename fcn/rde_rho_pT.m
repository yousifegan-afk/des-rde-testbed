function rho = rde_rho_pT(tab, gas, p, T)
%RDE_RHO_PT  Density [kg/m3] from pressure [Pa] and temperature [K] using the real-gas table.
G = tab.(gas);
lo = tab.rho(1); hi = tab.rho(end);
for k = 1:60
    mid = 0.5*(lo+hi);
    if rde_interp2(tab.rho, tab.T, G.p, mid, T) > p, hi = mid; else, lo = mid; end
end
rho = 0.5*(lo+hi);
end
