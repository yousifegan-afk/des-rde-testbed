function dx = rde_valve(xv, tgt, powered, stroke, tau, mode)
%RDE_VALVE  Valve position dynamics (0 closed .. 1 open): first-order servo, rate-limited to one
%   full stroke in 'stroke' seconds. Motor valves (F2a/b, O2a/b) hold position without power.
%   mode (fault): 0 normal, 1 stuck closed, 2 stuck open, 3 frozen.
tk = tgt;
if mode == 1, tk = 0; elseif mode == 2, tk = 1; end
rate = (tk - xv) / tau;
rmax = 1 / stroke;
rate = min(max(rate, -rmax), rmax);
if ~powered, rate = 0; end
if mode == 3, rate = 0; end
if (xv <= 0 && rate < 0) || (xv >= 1 && rate > 0), rate = 0; end
dx = rate;
end
