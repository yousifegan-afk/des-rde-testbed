function Q = rde_inverse_heatflux(R, P, opts)
%RDE_INVERSE_HEATFLUX  Wall heat flux from the recorded wall-thermocouple data, by the method of
%   Goto 2019 (JPP 35(1), Sec. III.B, Eq. 12) as used in Goto 2023 Sec. III.B:
%   - 1-D axisymmetric radial conduction, explicit finite differences, time step 1 ms,
%     radial step 2 mm (Goto 2023), C/C liner then copper housing, perfect contact,
%     outer surface adiabatic, initial temperature = first TC reading;
%   - material data as published (Goto 2019 Table 3): C/C k 35 W/m/K, 1650 kg/m3, 720 J/kg/K;
%     copper 403 W/m/K, 8930 kg/m3, 385 J/kg/K;
%   - the inner-wall heat flux is the fitting parameter, piecewise constant over 200 ms windows,
%     chosen by least squares so the computed temperature at the TC position (1 mm behind the
%     wall) matches the measured TC temperature.
%   Input is the TC data as recorded (SMT stream: R.meas(:,10:11), so for the ground test the
%   stair-stepped, delayed trace). The plant's own heat flux is NOT used.
%   opts.window (0.2 s), opts.future (1 = the paper's sequential fit; >1 = Beck future windows)
if nargin < 3, opts = struct(); end
if ~isfield(opts, 'window'), opts.window = 0.2; end
if ~isfield(opts, 'future'), opts.future = 1; end
dt = 1e-3; dr = 2e-3;
G.k   = [35 403]; G.rho = [1650 8930]; G.c = [720 385];
edges = (P.r_in:dr:P.r_out + 1e-9)';
nc = numel(edges) - 1;
rcm = 0.5*(edges(1:end-1) + edges(2:end));
cc = rcm < P.r_cc;                              % C/C cells, copper beyond
k = G.k(2)*ones(nc,1); k(cc) = G.k(1);
rc = G.rho(2)*G.c(2)*ones(nc,1); rc(cc) = G.rho(1)*G.c(1);
vol = 0.5*(edges(2:end).^2 - edges(1:end-1).^2);        % per radian per metre
Cap = rc .* vol;
% conductance between cells i and i+1 (series resistances through each half cell)
Gf = zeros(nc-1,1);
for i = 1:nc-1
    R1 = log(edges(i+1)/rcm(i)) / k(i); R2 = log(rcm(i+1)/edges(i+1)) / k(i+1);
    Gf(i) = 1/(R1 + R2);
end
itc = find(rcm >= P.r_in + P.tc_depth - 1e-9, 1);      % TC at 1 mm: centre of the first cell
nw = round(opts.window/dt);
tt = (R.t(1):dt:R.t(end))';
names = {'c','th'}; cols = [10 11];
Q.t = tt; Q.method = 'Goto 2019 Eq. 12 inverse (1 ms, 2 mm, 200 ms least-squares windows)';
% unit-flux response of the TC cell from a zero state (linear system: same for every window)
nf = opts.future;
S1 = local_run(zeros(nc,1), 1, nw*nf, dt, Cap, Gf, edges(1), itc);
for s = 1:2
    Tm = interp1(R.t, R.meas(:,cols(s)), tt, 'linear', 'extrap');
    T = Tm(1)*ones(nc,1);
    q = zeros(size(tt)); Tfit = zeros(size(tt));
    nwin = floor(numel(tt)/nw);
    for j = 1:nwin
        i0 = (j-1)*nw + 1;
        i1 = min(i0 + nw*nf - 1, numel(tt));
        m = i1 - i0 + 1;
        T0 = local_run(T, 0, m, dt, Cap, Gf, edges(1), itc);
        e = Tm(i0:i1) - T0(:);
        Sj = S1(1:m);
        qj = sum(e .* Sj) / max(sum(Sj.^2), eps);
        [Tw, T] = local_run(T, qj, nw, dt, Cap, Gf, edges(1), itc);
        q(i0:i0+nw-1) = qj; Tfit(i0:i0+nw-1) = Tw;
    end
    q(nwin*nw+1:end) = q(max(nwin*nw,1)); Tfit(nwin*nw+1:end) = NaN;
    Q.(['q_' names{s}]) = q; Q.(['T_fit_' names{s}]) = Tfit; Q.(['T_meas_' names{s}]) = Tm;
end
end

function [Ttc, T] = local_run(T, q, n, dt, Cap, Gf, r_in, itc)
% explicit march of the radial conduction model for n steps with inner-wall flux q [W/m2]
nc = numel(T); Ttc = zeros(n,1);
for i = 1:n
    fl = Gf .* (T(1:nc-1) - T(2:nc));          % flux from cell i to i+1 (per radian per metre)
    dT = zeros(nc,1);
    dT(1) = q * r_in;
    dT(1:nc-1) = dT(1:nc-1) - fl;
    dT(2:nc) = dT(2:nc) + fl;
    T = T + dt * dT ./ Cap;
    Ttc(i) = T(itc);
end
end
