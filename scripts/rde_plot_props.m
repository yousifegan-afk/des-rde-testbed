function T = rde_plot_props(R, P, outdir)
%RDE_PLOT_PROPS  Real-gas views of the run with CoolProp and Cantera (Phase 5, decision 3).
%   1. Tank blowdown paths of CH4 and O2 on p-h and T-s diagrams, from the RECORDED tank-line
%      pressure and temperature (SMT channels), real gas (CoolProp) against the ideal-gas
%      isentrope from the same start state.
%   2. Density and compressibility factor Z = p/(rho R T) of both tanks against time.
%   3. Eq. 1 mass reconciliation: propellant used from the recorded p, T with real-gas density
%      (as the paper did with REFPROP), with ideal-gas density, and the plant's true mass change.
%   4. Cantera equilibrium (GRI-Mech 3.0) c* and T_ad against equivalence ratio at the run's mean
%      chamber pressure, with the run's operating point (Eq. 2 phi, measured p_c).
%   T = table of the mass reconciliation. Figures go to <outdir>/plots, numbers to props.csv.
pd = fullfile(outdir, 'plots'); if ~exist(pd, 'dir'), mkdir(pd); end
C = rde_colors();
t = R.t - R.t_ign;
fl = {'Methane','Oxygen'}; nm = {'CH4','O2'}; col = {C.fuel, C.ox};
p = {R.meas(:,1), R.meas(:,2)}; Tm = {R.meas(:,3), R.meas(:,4)};
V = [P.V_f P.V_o]; Rg = [P.R_f P.R_o]; gm = [P.gam_f P.gam_o];
% state paths over the flow window only (tank valves open), 50 Hz is plenty
flow = R.y(:,7) > 1e-3 | R.y(:,8) > 1e-3;
if ~any(flow), flow = true(size(R.t)); end
k = find(flow, 1):max(1, round(0.02/median(diff(R.t)))):find(flow, 1, 'last');
ok = false;
try
    rde_cp('D', 'P', 1e6, 'T', 290, 'Methane'); ok = true;
catch err
    warning('rde_plot_props:coolprop', 'CoolProp not available (%s): property plots skipped.', err.message);
end
T = table();
if ~ok, return, end
H = cell(1,2); Sx = cell(1,2); D = cell(1,2); Z = cell(1,2); Hi = cell(1,2); Si = cell(1,2); Ti = cell(1,2);
for j = 1:2
    pj = p{j}(k); Tj = Tm{j}(k);
    H{j} = rde_cp('H', 'P', pj, 'T', Tj, fl{j}); Sx{j} = rde_cp('S', 'P', pj, 'T', Tj, fl{j});
    D{j} = rde_cp('D', 'P', pj, 'T', Tj, fl{j}); Z{j} = pj ./ (D{j} .* Rg(j) .* Tj);
    % ideal-gas isentrope from the first state, with CoolProp h, s on the same reference
    g = gm(j); Ti{j} = Tj(1) * (pj/pj(1)).^((g-1)/g);
    cp0 = g*Rg(j)/(g-1);
    Hi{j} = H{j}(1) + cp0*(Ti{j} - Tj(1));
    Si{j} = Sx{j}(1) + cp0*log(Ti{j}/Tj(1)) - Rg(j)*log(pj/pj(1));
end
%% 1. p-h and T-s state paths
f = local_fig('Position', [50 50 1100 520]);
ax = subplot(1,2,1); local_style(ax, C);
for j = 1:2
    plot(ax, H{j}/1e3, p{j}(k)/1e6, '-', 'Color', col{j}, 'LineWidth', 1.6);
    plot(ax, Hi{j}/1e3, p{j}(k)/1e6, '--', 'Color', col{j}, 'LineWidth', 1.0);
end
set(ax, 'YScale', 'log'); xlabel(ax, 'h, kJ/kg (CoolProp reference)'); ylabel(ax, 'p, MPa');
title(ax, 'Tank blowdown on p-h: real gas (solid, recorded p_t, T_t) vs ideal isentrope (dashed)', 'FontSize', 9, 'FontWeight', 'normal');
legend(ax, {'CH_4 real','CH_4 ideal','O_2 real','O_2 ideal'}, 'Location', 'best', 'FontSize', 8, 'Box', 'off');
ax = subplot(1,2,2); local_style(ax, C);
for j = 1:2
    plot(ax, Sx{j}/1e3, Tm{j}(k), '-', 'Color', col{j}, 'LineWidth', 1.6);
    plot(ax, Si{j}/1e3, Ti{j}, '--', 'Color', col{j}, 'LineWidth', 1.0);
end
xlabel(ax, 's, kJ/kg/K'); ylabel(ax, 'T, K');
tl = {'T-s during outflow: wall heating pulls the gas off the isentrope'};
if P.tm.ground_tc, tl{2} = '(steps: 0.5 s holds of the ground TC logging path)'; end
title(ax, tl, 'FontSize', 9, 'FontWeight', 'normal');
save_png(f, fullfile(pd, 'props_ph_Ts.png'));
%% 2. density and Z against time
f = local_fig('Position', [50 50 1000 600]);
ax = subplot(2,1,1); local_style(ax, C);
for j = 1:2, plot(ax, t(k), D{j}, 'Color', col{j}, 'LineWidth', 1.4); end
ylabel(ax, '\rho, kg/m^3'); xlim(ax, t(k([1 end]))); legend(ax, nm, 'FontSize', 8, 'Box', 'off');
title(ax, 'Tank gas density from the recorded p_t, T_t (CoolProp)', 'FontSize', 9, 'FontWeight', 'normal');
ax = subplot(2,1,2); local_style(ax, C);
for j = 1:2, plot(ax, t(k), Z{j}, 'Color', col{j}, 'LineWidth', 1.4); end
xlim(ax, t(k([1 end])));
ylabel(ax, 'Z = p / (\rho R T)'); xlabel(ax, 'Time from ignition, s');
title(ax, 'Compressibility factor: how far an ideal-gas Eq. 1 would be off', 'FontSize', 9, 'FontWeight', 'normal');
save_png(f, fullfile(pd, 'props_density_Z.png'));
%% 3. Eq. 1 mass reconciliation
Q = R.paper; dt = median(diff(R.t));
row = {};
for j = 1:2
    s = 'f'; if j == 2, s = 'o'; end
    pb = Q.(['p_before_' s]); Tb = Q.(['T_before_' s]); pa = Q.(['p_after_' s]); Ta = Q.(['T_after_' s]);
    real_dm = V(j) * (rde_cp('D','P',pb,'T',Tb,fl{j}) - rde_cp('D','P',pa,'T',Ta,fl{j}));
    ideal_dm = V(j) * (pb/(Rg(j)*Tb) - pa/(Rg(j)*Ta));
    true_dm = sum(R.y(:, 6+j)) * dt;
    row(end+1,:) = {nm{j}, real_dm*1e3, ideal_dm*1e3, true_dm*1e3, 100*(ideal_dm/real_dm - 1)}; %#ok<AGROW>
end
T = cell2table(row, 'VariableNames', {'propellant','Eq1_real_gas_g','Eq1_ideal_gas_g','plant_truth_g','ideal_error_pct'});
writetable(T, fullfile(outdir, 'props.csv'));
f = local_fig('Position', [50 50 800 420]);
ax = axes(f); local_style(ax, C);
b = bar(ax, [T.Eq1_real_gas_g T.Eq1_ideal_gas_g T.plant_truth_g], 'grouped');
b(1).FaceColor = C.s1; b(2).FaceColor = C.s4; b(3).FaceColor = C.muted;
set(ax, 'XTick', 1:height(T), 'XTickLabel', T.propellant); xlim(ax, [0.5 height(T)+0.5]); ylabel(ax, 'propellant used, g');
legend(ax, {'Eq. 1, real gas (CoolProp; paper used REFPROP)','Eq. 1, ideal gas','plant truth'}, 'Location', 'northwest', 'FontSize', 8, 'Box', 'off');
title(ax, sprintf('Eq. 1 mass reconciliation: ideal gas would be off by %+.0f %% (CH_4), %+.0f %% (O_2)', T.ideal_error_pct), ...
    'FontSize', 9, 'FontWeight', 'normal');
save_png(f, fullfile(pd, 'props_mass_reconciliation.png'));
%% 4. Cantera c* and T_ad against phi
burn = R.comb(:,1) > 0.5 & R.meas(:,8) > P.lim.pc_light;
if any(burn)
    pcm = mean(R.meas(burn, 8)); phm = Q.phi_avg;
    ph = P.tab.phi; cs = zeros(size(ph)); Ta = zeros(size(ph));
    for i = 1:numel(ph)
        cs(i) = rde_interp2(P.tab.phi, P.tab.pc, P.tab.cstar, ph(i), pcm);
        Ta(i) = rde_interp2(P.tab.phi, P.tab.pc, P.tab.Tad, ph(i), pcm);
    end
    f = local_fig('Position', [50 50 900 450]);
    ax = axes(f); local_style(ax, C);
    yyaxis(ax, 'left'); plot(ax, ph, cs, '-', 'Color', C.s1, 'LineWidth', 1.6); ylabel(ax, 'c^*, m/s'); ax.YColor = C.s1;
    plot(ax, phm, rde_interp2(P.tab.phi, P.tab.pc, P.tab.cstar, phm, pcm), 'o', 'Color', C.s1, 'MarkerFaceColor', C.s1);
    plot(ax, ph, P.eta_cstar*cs, ':', 'Color', C.s1, 'LineWidth', 1.0);
    yyaxis(ax, 'right'); plot(ax, ph, Ta, '-', 'Color', C.s2, 'LineWidth', 1.6); ylabel(ax, 'T_{ad}, K'); ax.YColor = C.s2;
    plot(ax, phm, rde_interp2(P.tab.phi, P.tab.pc, P.tab.Tad, phm, pcm), 'o', 'Color', C.s2, 'MarkerFaceColor', C.s2);
    xlabel(ax, '\Phi');
    title(ax, sprintf(['CH_4/O_2 equilibrium (Cantera, GRI-Mech 3.0) at p_c = %.2f MPa; dots: this run (\\Phi = %.2f from Eq. 2); ' ...
        'dotted: c^* x %.2f used by the model'], pcm/1e6, phm, P.eta_cstar), 'FontSize', 9, 'FontWeight', 'normal');
    save_png(f, fullfile(pd, 'props_cstar_Tad.png'));
end
end

function local_style(ax, C)
hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
set(ax, 'Color', 'w', 'FontSize', 8, 'XColor', C.muted, 'YColor', C.muted, 'GridColor', C.grid, 'GridAlpha', 1);
end

function save_png(f, file)
sz = f.UserData;
set(f, 'PaperUnits', 'inches', 'PaperPositionMode', 'manual', 'PaperPosition', [0 0 sz/100], 'PaperSize', sz/100);
print(f, file, '-dpng', '-r150');
close(f);
end

function f = local_fig(varargin)
f = figure('Visible','off','Color','w',varargin{:});
k = find(strcmpi(varargin, 'Position'), 1);
f.UserData = varargin{k+1}(3:4);
try, f.Theme = 'light'; catch, end
end
