function out = rde_fit_wall(rawfile, opts)
%RDE_FIT_WALL  Re-fit the wall heat-transfer model to BOTH published wall data sets of the flight
%   test (Goto 2023 Fig. 9a): the thermocouple histories and the heat flux the authors derived
%   from them by inverse conduction (Goto 2019 method, rde_inverse_heatflux).
%
%   The plant's heat flux is q = Kh * G^m * (eta_Taw*T_ad - T_wall); the TC reads the wall 1 mm
%   deep through a first-order lag tau_TC. Phase 2 fitted Kh and tau_TC to the TC traces alone,
%   with the C/C conductivity as a free parameter; that left the heat flux unconstrained.
%   Here the C/C conductivity is the published value (Goto 2019 Table 3, 35 W/m/K) and Kh_c,
%   Kh_th, tau_TC (and optionally m) are fitted so that (a) the simulated TC matches the flight
%   TC and (b) the paper's own inverse method, applied to the simulated TC, returns the paper's
%   heat flux.  Inputs: raw.mat of a flight run (G, T_ad, burn flag), opts.m (exponent, default
%   free), opts.k_cc (default 35, Goto 2019 Table 3), opts.x = [Kh_c Kh_th tau_TC m] to only
%   evaluate a parameter set.
if nargin < 2, opts = struct(); end
L = load(rawfile); Rr = L.Rraw;
S = rde_scenario('flight'); [~, P] = rde_model_vars(S);
if isfield(opts, 'k_cc'), P.k_cc = opts.k_cc; else, P.k_cc = 35; end
P.wall = local_wall(P);
t_ign = S.t_fire + S.seq.t_ignA;
D = rde_reference('flight'); W = rde_reference('flight_wallT');
td = D.t_from_ignition_s;
fit_m = ~isfield(opts, 'm');
x0 = [log(P.Kh_c) log(P.Kh_th) log(0.5) 0.8];
if ~fit_m, x0(4) = opts.m; end
f = @(x) local_cost(x, fit_m, opts, Rr, P, t_ign, td, D, W);
o = optimset('Display', 'iter', 'MaxFunEvals', 160, 'TolX', 1e-3, 'TolFun', 1e-3);
if isfield(opts, 'x')                         % evaluate a given set: [Kh_c Kh_th tau_TC m]
    x = [log(opts.x(1:3)) opts.x(4)];
elseif fit_m
    x = fminsearch(f, x0, o);
else
    x = fminsearch(@(z) f([z opts.m]), x0(1:3), o); x = [x opts.m];
end
[c, M] = f(x);
out.Kh_c = exp(x(1)); out.Kh_th = exp(x(2)); out.tau_TC = exp(x(3)); out.m = x(4); out.cost = c; out.M = M;
fprintf('Kh_c %.2f  Kh_th %.2f  tau_TC %.3f s  m %.3f  | TC rms %.0f / %.0f K  q rms %.2f / %.2f MW/m2\n', ...
    out.Kh_c, out.Kh_th, out.tau_TC, out.m, M.eTc, M.eTth, M.eqc, M.eqth);
end

function [c, M] = local_cost(x, ~, ~, Rr, P, t_ign, td, D, W)
Kh = exp(x(1:2)); tau = exp(x(3)); m = min(max(x(4), 0.5), 1.3);
dt = 1e-3; t = (Rr.t(1):dt:Rr.t(end))';
G  = interp1(Rr.t, Rr.y(:,36), t); Tad = interp1(Rr.t, Rr.y(:,37), t);
md = interp1(Rr.t, Rr.y(:,9), t); burn = interp1(Rr.t, double(Rr.comb(:,1) > 0.5), t, 'previous') > 0.5;
Wl = P.wall; n = Wl.n;
Tw = P.T_amb*ones(n,2); TC = P.T_amb*[1 1];
Ttc = zeros(numel(t), 2); q = zeros(numel(t), 2);
Gs = [G md/P.A_th];
P.tau_TC = tau;
for i = 1:numel(t)
    for s = 1:2
        qq = 0;
        if burn(i), qq = Kh(s) * Gs(i,s)^m * max(P.eta_Taw*Tad(i) - Tw(1,s), 0); end
        [dTw, dTC, ~] = rde_wall_station(Tw(:,s), TC(s), qq, P);
        Tw(:,s) = Tw(:,s) + dt*dTw; TC(s) = TC(s) + dt*dTC;
        Ttc(i,s) = TC(s); q(i,s) = qq;
    end
end
R.t = t(1:round(P.Ts_daq/dt):end); R.meas = zeros(numel(R.t), 14);
R.meas(:,10) = interp1(t, Ttc(:,1), R.t); R.meas(:,11) = interp1(t, Ttc(:,2), R.t);
Q = rde_inverse_heatflux(R, P);
tr = t - t_ign; tq = Q.t - t_ign;
e1 = local_rms(tr, Ttc(:,1), W.t_from_ignition, W.Tc, [0 9.5]);
e2 = local_rms(tr, Ttc(:,2), W.t_from_ignition, W.Tth, [0 9.5]);
e3 = local_rms(tq, Q.q_c/1e6, td, D.qw_c, [0.5 7.2]);
e4 = local_rms(tq, Q.q_th/1e6, td, D.qw_th, [0.5 7.2]);
c = (e1/50)^2 + (e2/50)^2 + (e3/0.4)^2 + (e4/0.4)^2;
M = struct('eTc', e1, 'eTth', e2, 'eqc', e3, 'eqth', e4, 't', tr, 'Ttc', Ttc, 'q', q, 'tq', tq, 'qinv', [Q.q_c Q.q_th]);
end

function e = local_rms(tm, ym, tr, yr, win)
k = tr >= win(1) & tr <= win(2) & ~isnan(yr);
v = interp1(tm, ym, tr(k)) - yr(k); v = v(~isnan(v));
e = sqrt(mean(v.^2));
end

function W = local_wall(P)
% copy of rde_params/local_wall
n  = P.n_cc + P.n_cu;
ecc = P.r_in + (P.r_cc-P.r_in)*(0:P.n_cc)/P.n_cc;
ecu = P.r_cc + (P.r_out-P.r_cc)*(1:P.n_cu)/P.n_cu;
W.edges = [ecc ecu];
W.r     = 0.5*(W.edges(1:end-1)+W.edges(2:end));
W.k     = [P.k_cc*ones(1,P.n_cc)  P.k_cu*ones(1,P.n_cu)];
W.rc    = [P.rho_cc*P.c_cc*ones(1,P.n_cc)  P.rho_cu*P.c_cu*ones(1,P.n_cu)];
W.vol   = 0.5*(W.edges(2:end).^2 - W.edges(1:end-1).^2);
W.n     = n;
W.r_tc  = P.r_in + P.tc_depth;
end
