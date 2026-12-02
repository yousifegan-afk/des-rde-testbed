function pple = rde_plenum(mdot, pc, Cd, A, R, T, g, s)
%RDE_PLENUM  Injector plenum pressure for a given flow into the chamber (Goto 2021, Eq. 11):
%   mdot = Cd * flow(pple -> pc) through the effective area A(1 - s*pc/pple).
%   s > 0 while burning: the detonation's backflow blocks part of the injector area. [G21]
if mdot <= 1e-9, pple = pc; return; end
lo = pc; hi = pc + 40e6;
for k = 1:50
    mid = 0.5*(lo+hi);
    Aef = A * max(0.05, 1 - s*pc/mid);
    if Cd * rde_nozzle_flow(mid, pc, T, R, g, Aef) < mdot, lo = mid; else, hi = mid; end
end
pple = 0.5*(lo+hi);
end
