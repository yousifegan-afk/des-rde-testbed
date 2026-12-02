function FL = rde_flight_perf(R, P)
%RDE_FLIGHT_PERF  Flight thrust, Isp, velocity change and spin-up from the recorded data, by the
%   method of Goto 2023 Sec. III.D:
%   - IMU at 10 Hz (SMT stream): a_y,CG from Eq. 6 with the measured angular rates (their time
%     derivatives by central differences) and the published IMU position;
%   - the translational acceleration before the run is subtracted (removes the offset/bias);
%   - F(dAy) = M * dAy with the published total mass 389.5 kg;
%   - F(pc) = C_F p_c,rde A_th (Eqs. 7-8): frozen isentropic exit pressure for eps_e = 6.1, gamma
%     from the Cantera table at the recorded p_c and the Eq. 2 equivalence ratio, p_b = 0.1 Pa;
%   - Isp(t) = F / (g mdot) with mdot from Eqs. 1-2 (R.paper);
%   - dv = integral of dAy; spin-up dw_y and the mean torque Iy dw_y / t_burn.
%   Returns [] fields for the ground test (the stand reacts the thrust).
FL = struct('F_avg', NaN, 'Fpc_avg', NaN, 'Isp_avg', NaN, 'dv', NaN, 'dwy_deg', NaN, 'torque', NaN, ...
    'Isp_cold_meas', NaN, 'Isp_cold_ideal', NaN);
if P.veh.flight < 0.5, return, end
g0 = 9.80665; M = P.veh.M0; r = P.imu.r;
k = find(R.imu_new > 0.5);
t = R.t(k); A = R.imu(k,:);
w = A(:,4:6); dw = zeros(size(w));
for j = 1:3, dw(:,j) = gradient(w(:,j), t); end
ay_cg = A(:,2) - (w(:,1).*w(:,2) + dw(:,3))*r(1) + (w(:,1).^2 + w(:,3).^2)*r(2) - (w(:,2).*w(:,3) - dw(:,1))*r(3);
% valve opening (RS solenoids) and the burn period (as for the other burn averages)
iopen = find(R.ctrl(:,1) > 0.5 | R.ctrl(:,2) > 0.5, 1);
t_open = R.t(iopen);
pre = t > t_open - 1.0 & t < t_open - 0.1;
dA = ay_cg - mean(ay_cg(pre));
burn = R.comb(:,1) > 0.5 & R.meas(:,8) > P.lim.pc_light;
tb0 = R.t(find(burn,1)); tb1 = R.t(find(burn,1,'last'));
inb = t >= tb0 & t <= tb1;
FL.t = t - R.t_ign; FL.ay_cg = ay_cg; FL.dA = dA;
FL.F = M * dA;
FL.F_avg = mean(FL.F(inb));
after = t >= t_open;
FL.v = zeros(size(t)); FL.v(after) = cumtrapz(t(after), dA(after));
FL.dv = FL.v(end);
% thrust from chamber pressure, Eqs. 7-8
pc = R.meas(:,8);
phi = R.paper.phi; phi(phi <= 0) = 1;
gam = zeros(size(pc)); Fpc = zeros(size(pc));
for i = 1:numel(pc)
    if burn(i)
        gam(i) = rde_interp2(P.tab.phi, P.tab.pc, P.tab.gam, min(max(phi(i), P.tab.phi(1)), P.tab.phi(end)), ...
            min(max(pc(i), P.tab.pc(1)), P.tab.pc(end)));
        Fpc(i) = local_cf(gam(i), P.eps_e, pc(i), P.pb) * pc(i) * P.A_th;
    end
end
FL.F_pc = Fpc; FL.t_pc = R.t - R.t_ign;
FL.Fpc_avg = mean(Fpc(burn));
% specific impulse with the Eq. 2 mass flow
md = interp1(R.t, R.paper.mdot_t, t);
FL.Isp = FL.F ./ (g0 * max(md, 1e-3)); FL.Isp(md < 0.05) = NaN;    % only while the valves are open
FL.Isp_avg = sum(FL.F(inb)) / (g0 * sum(md(inb)));
% cold-flow check (Sec. III.D, Eqs. 9-10): before ignition the measured Isp should match the ideal
% cold-gas value from the nozzle geometry and the propellant gas properties
kc = t > t_open + 0.8 & t < R.t_ign - 0.1 & md > 0.05;
FL.Isp_cold_meas = mean(FL.Isp(kc));
mf = interp1(R.t, R.paper.mdot_f, t(kc)); mo = interp1(R.t, R.paper.mdot_o, t(kc));
Tf = interp1(R.t, R.meas(:,3), t(kc)); To = interp1(R.t, R.meas(:,4), t(kc));
Rm = (mf*P.R_f + mo*P.R_o)./(mf + mo); gm = (mf*P.gam_f + mo*P.gam_o)./(mf + mo); Tm = (mf.*Tf + mo.*To)./(mf + mo);
Ic = zeros(size(Rm));
for i = 1:numel(Rm)
    cs = sqrt(Rm(i)*Tm(i)/gm(i) * ((gm(i)+1)/2)^((gm(i)+1)/(gm(i)-1)));      % Eq. 10
    Ic(i) = local_cf(gm(i), P.eps_e, 1, 0) * cs / g0;                           % Eq. 9, vacuum
end
FL.Isp_cold_ideal = mean(Ic);
% spin-up and torque
wy = w(:,2);
before = t > t_open - 1.0 & t < t_open - 0.1;
post = t > tb1 + 0.5 & t < tb1 + 1.5;
FL.dwy_deg = (mean(wy(post)) - mean(wy(before))) * 180/pi;
FL.torque = P.veh.Iy * FL.dwy_deg*pi/180 / (tb1 - tb0);
FL.wy_deg = wy * 180/pi;
end

function CF = local_cf(g, eps, pc, pb)
% Eq. 8 with the frozen isentropic exit pressure for area ratio eps
pe = local_pe(g, eps) * pc;
CF = sqrt(2*g^2/(g-1) * (2/(g+1))^((g+1)/(g-1)) * (1 - (pe/pc)^((g-1)/g))) + (pe - pb)/pc * eps;
end

function x = local_pe(g, eps)
% pressure ratio pe/pc for supersonic exit at area ratio eps (bisection on Mach number)
f = @(M) (1./M).*((2/(g+1))*(1 + (g-1)/2*M.^2)).^((g+1)/(2*(g-1))) - eps;
a = 1.0001; b = 20;
for i = 1:80
    m = 0.5*(a+b);
    if f(m) > 0, b = m; else, a = m; end   % f increases with M on the supersonic branch
end
Me = 0.5*(a+b);
x = (1 + (g-1)/2*Me^2)^(-g/(g-1));
end
