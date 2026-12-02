function x = rde_pair(xa, xb)
%RDE_PAIR  Effective opening of two valves in parallel (redundant pair, K22 Fig. 9).
x = 1 - (1 - xa) * (1 - xb);
end
