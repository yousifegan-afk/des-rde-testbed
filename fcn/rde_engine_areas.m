function [A_th, A_if, A_io] = rde_engine_areas(fa, P, F)
%RDE_ENGINE_AREAS  Throat and injector areas, with the injected faults applied
%   (throat blockage, injector erosion). fa = fault active (logical), F = fault settings.
A_th = P.A_th;  A_if = P.A_inj_f;  A_io = P.A_inj_o;
if fa
    A_th = A_th * F.throat_area_mult;
    A_if = A_if * F.inj_area_mult;  A_io = A_io * F.inj_area_mult;
end
end
