function rde_plot_run(R, P, outdir)
%RDE_PLOT_RUN  Standard figures for a run: Fig. 9-style overview (with paper data where available),
%   sequence/actuation timeline and propulsive performance. PNGs go to <outdir>/plots.
pd = fullfile(outdir, 'plots'); if ~exist(pd, 'dir'), mkdir(pd); end
C = rde_colors();
t = R.t - R.t_ign; y = R.y; m = R.meas;
tl = [max(t(1), -4) min(t(end), 12)];
ref = [];
switch R.S.name
    case 'ground', ref = rde_reference('ground'); refT = rde_reference('ground_wallT');
    case 'flight', ref = rde_reference('flight'); refT = rde_reference('flight_wallT');
end
burn = R.comb(:,1) > 0.5;

%% ---- Fig. 9-style overview -------------------------------------------------------
f = local_fig('Position',[50 50 900 1300]);
ax = cell(7,1);
ax{1} = panel(7,1,'Tank line pressure, MPa');
plot(t, m(:,2)/1e6, 'Color', C.ox, 'LineWidth', 1.3); plot(t, m(:,1)/1e6, 'Color', C.fuel, 'LineWidth', 1.3);
if ~isempty(ref), refdots(ref.t_from_ignition_s, ref.pt_o, C); refdots(ref.t_from_ignition_s, ref.pt_f, C); end
leg({'p_{t,o} (O_2)','p_{t,f} (CH_4)'}, ref);
ax{2} = panel(7,2,'Tank gas temperature, K');
plot(t, m(:,4), 'Color', C.ox, 'LineWidth', 1.3); plot(t, m(:,3), 'Color', C.fuel, 'LineWidth', 1.3);
if ~isempty(ref), refdots(ref.t_from_ignition_s, ref.Tt_o, C); refdots(ref.t_from_ignition_s, ref.Tt_f, C); end
leg({'T_{t,o}','T_{t,f}'}, ref);
ax{3} = panel(7,3,'Plenum and chamber pressure, MPa');
plot(t, m(:,5)/1e6, 'Color', C.fuel, 'LineWidth', 1.1); plot(t, m(:,6)/1e6, '--', 'Color', C.fuel, 'LineWidth', 1.1); plot(t, m(:,7)/1e6, 'Color', C.ox, 'LineWidth', 1.1);
plot(t, m(:,8)/1e6, 'Color', C.s3, 'LineWidth', 1.1); plot(t, m(:,9)/1e6, 'Color', C.s7, 'LineWidth', 1.1);
if ~isempty(ref)
    refdots(ref.t_from_ignition_s, ref.pple_f1, C); refdots(ref.t_from_ignition_s, ref.pple_f2, C); refdots(ref.t_from_ignition_s, ref.pple_o, C);
    refdots(ref.t_from_ignition_s, ref.pc, C); refdots(ref.t_from_ignition_s, ref.pth, C);
end
leg({'p_{ple,f1}','p_{ple,f2}','p_{ple,o}','p_{c,rde}','p_{th,rde}'}, ref);
ax{4} = panel(7,4,'Wall heat flux, MW/m^2  (inverse conduction on the recorded TC data, Goto 2019; thin dashed = plant truth)');
Q = R.heat; tq = Q.t - R.t_ign;
plot(tq, Q.q_c/1e6, 'Color', C.s3, 'LineWidth', 1.3); plot(tq, Q.q_th/1e6, 'Color', C.s7, 'LineWidth', 1.3);
if ~isempty(ref)
    qc = ref.qw_c; qc(qc >= 5.4) = NaN;            % ground trace digitising saturated at the axis top
    refdots(ref.t_from_ignition_s, qc, C); refdots(ref.t_from_ignition_s, ref.qw_th, C);
end
leg({'q_{w,c}','q_{w,th}'}, ref);
plot(t, y(:,20)/1e6, '--', 'Color', C.s3, 'LineWidth', 0.7);
plot(t, y(:,21)/1e6, '--', 'Color', C.s7, 'LineWidth', 0.7);
ax{5} = panel(7,5,'Wall thermocouple, K');
plot(t, m(:,10), 'Color', C.s3, 'LineWidth', 1.3); plot(t, m(:,11), 'Color', C.s7, 'LineWidth', 1.3);
if ~isempty(ref)
    if strcmp(R.S.name,'ground')
        stairs(refT.X_start - 24.93, refT.Tc, 'Color', C.ref, 'LineWidth', 0.8);
        stairs(refT.X_start - 24.93, refT.Tth, 'Color', C.ref, 'LineStyle', ':', 'LineWidth', 0.8);
    else
        refdots(refT.t_from_ignition, refT.Tc, C); refdots(refT.t_from_ignition, refT.Tth, C);
    end
end
leg({'T_{c,rde}','T_{th,rde}'}, ref);
ax{6} = panel(7,6,'Mass flow, g/s  (Eq. 2 on DAQ p_t, T_t as in the paper; thin dashed = plant truth)');
Q = R.paper;
plot(t, Q.mdot_t*1e3, 'Color', C.s6, 'LineWidth', 1.3); plot(t, Q.mdot_o*1e3, 'Color', C.ox, 'LineWidth', 1.3);
plot(t, Q.mdot_f*1e3, 'Color', C.fuel, 'LineWidth', 1.3);
plot(t, y(:,9)*1e3, '--', 'Color', C.s6, 'LineWidth', 0.6, 'HandleVisibility', 'off');
plot(t, y(:,8)*1e3, '--', 'Color', C.ox, 'LineWidth', 0.6, 'HandleVisibility', 'off');
plot(t, y(:,7)*1e3, '--', 'Color', C.fuel, 'LineWidth', 0.6, 'HandleVisibility', 'off');
if ~isempty(ref)
    refdots(ref.t_from_ignition_s, ref.mdot_t, C); refdots(ref.t_from_ignition_s, ref.mdot_ox, C); refdots(ref.t_from_ignition_s, ref.mdot_f, C);
end
leg({'total','O_2','CH_4'}, ref);
ax{7} = panel(7,7,'Equivalence ratio \Phi  (from Eq. 2 flows; thin dashed = plant truth)');
plot(t, R.paper.phi, 'Color', C.s1, 'LineWidth', 1.3);
plot(t, y(:,10), '--', 'Color', C.s1, 'LineWidth', 0.6, 'HandleVisibility', 'off');
if ~isempty(ref), refdots(ref.t_from_ignition_s, ref.phi, C); end
if ~isempty(ref), leg({'model'}, ref); end
xlabel('Time from ignition, s');
for i = 1:7, xlim(ax{i}, tl); shade(ax{i}, t, burn, C); end
titletxt = sprintf('%s  |  %s', upper(R.S.name), R.S.description);
annotation(f, 'textbox', [0.08 0.965 0.9 0.03], 'String', titletxt, 'EdgeColor', 'none', ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', C.text);
save_png(f, fullfile(pd, 'fig9_overview.png'));

%% ---- sequence / actuation ----------------------------------------------------------
f = local_fig('Position',[50 50 900 1100]);
panel(5,1,'Valve commands (PDU outputs)');
names = {'RSa','RSb','F2a','F2b','O2a','O2b','NRF'};
cols = {C.s1, C.s1, C.fuel, C.fuel, C.ox, C.ox, C.s7};
for k = 1:7
    stairs(t, R.ctrl(:,k)*0.8 + (8-k), 'Color', cols{k}, 'LineWidth', 1.2);
end
set(gca, 'YTick', 1:7, 'YTickLabel', fliplr(names)); ylim([0.5 8.2]);
panel(5,2,'Valve positions');
vn = {'F2a','F2b','O2a','O2b','RFa','RFb','ROa','ROb'};
vc = {C.fuel, C.fuel, C.ox, C.ox, C.fuel, C.fuel, C.ox, C.ox}; vs = {'-','--','-','--','-','--','-','--'};
for k = 1:8
    plot(t, y(:,27+k)*0.8 + (9-k), 'Color', vc{k}, 'LineStyle', vs{k}, 'LineWidth', 1.2);
end
set(gca, 'YTick', 1:8, 'YTickLabel', fliplr(vn)); ylim([0.5 9.2]);
panel(5,3,'Igniters fired and combustion');
stairs(t, R.ctrl(:,8)*0.8 + 3, 'Color', C.s2, 'LineWidth', 1.2);
stairs(t, R.ctrl(:,9)*0.8 + 2, 'Color', C.s5, 'LineWidth', 1.2);
stairs(t, R.comb(:,1)*0.8 + 1, 'Color', C.s3, 'LineWidth', 1.2);
stairs(t, R.comb(:,2)/3*0.8 + 0, 'Color', C.s7, 'LineWidth', 1.2);
set(gca, 'YTick', 0:3, 'YTickLabel', {'waves (0-3)','burning','ign B','ign A'}); ylim([-0.3 4]);
panel(5,4,'Sequencer state');
sn = {'SAFE','MANUAL','ARMED','PRECHARGE','OX OPEN','FUEL OPEN','IGN A','BURN','SHUTDOWN','ABORT','VENT','COMPLETE'};
stairs(t, R.ctrl(:,10), 'Color', C.s1, 'LineWidth', 1.4);
set(gca, 'YTick', 0:11, 'YTickLabel', sn); ylim([-0.5 11.5]);
ab = max(R.ctrl(:,11));
if ab > 0
    ia = find(R.ctrl(:,11) > 0, 1);
    text(t(ia), 9.6, sprintf('  ABORT %d: %s', ab, rde_abort_text(ab)), 'Color', C.alert, 'FontWeight', 'bold', 'FontSize', 9);
end
panel(5,5,sprintf('Avionics: rocket timer, PDU (ignition authority: %s)', local_mode(R)));
if isfield(R, 'avx') && size(R.avx, 2) >= 10
    an = {'arm permission','timer trigger','timer shot A','timer shot B','continuity OK','E-stop','relay closed','CPU request A','CPU request B'};
    ai = [1 2 3 4 5 6 8 9 10];
    ac = {C.s1, C.s1, C.s2, C.s5, C.s3, C.alert, C.s7, C.s2, C.s5};
    for k = 1:numel(ai)
        stairs(t, R.avx(:,ai(k))*0.8 + (numel(ai)-k), 'Color', ac{k}, 'LineWidth', 1.1);
    end
    set(gca, 'YTick', 0:numel(ai)-1, 'YTickLabel', fliplr(an)); ylim([-0.3 numel(ai)+0.2]);
end
xlabel('Time from ignition A, s');
axs = findobj(f, 'Type', 'axes'); for i = 1:numel(axs), xlim(axs(i), [t(1) t(end)]); end
save_png(f, fullfile(pd, 'sequence.png'));

%% ---- performance ---------------------------------------------------------------------
f = local_fig('Position',[50 50 900 700]);
panel(3,1,'Thrust, N'); plot(t, y(:,16), 'Color', C.s1, 'LineWidth', 1.4);
if strcmp(R.S.name,'flight'), plot(tl, [518 518], ':', 'Color', C.ref); text(tl(1)+0.2, 540, 'paper mean 518 N', 'Color', C.ref, 'FontSize', 8); end
panel(3,2,'Specific impulse, s'); plot(t, y(:,17), 'Color', C.s1, 'LineWidth', 1.4);
if strcmp(R.S.name,'flight'), plot(tl, [290 290], ':', 'Color', C.ref); text(tl(1)+0.2, 305, 'paper 290 \pm 18 s', 'Color', C.ref, 'FontSize', 8); end
panel(3,3,'Thrust coefficient C_F'); plot(t, y(:,18), 'Color', C.s1, 'LineWidth', 1.4);
if any(y(:,19) > 0.5), text(tl(1)+0.2, max(y(:,18))*0.9+0.05, 'nozzle flow separated (Summerfield criterion)', 'Color', C.muted, 'FontSize', 8); end
xlabel('Time from ignition, s');
axs = findobj(f, 'Type', 'axes'); for i = 1:numel(axs), xlim(axs(i), tl); end
save_png(f, fullfile(pd, 'performance.png'));

%% ---- flight: Goto 2023 Fig. 13 from the IMU record -----------------------------------
if isfield(R, 'flight') && isfield(R.flight, 't')
    FL = R.flight;
    f = local_fig('Position',[50 50 900 1000]);
    panel(5,1,'Velocity change \Deltav_y, m/s  (integral of IMU \Deltaa_{y,CG})');
    plot(FL.t, FL.v, 'Color', C.s1, 'LineWidth', 1.4); plot(tl, [8 8], ':', 'Color', C.ref);
    panel(5,2,'Axial acceleration \Deltaa_{y,CG}, m/s^2  (Eq. 6, pre-run offset removed)');
    plot(FL.t, FL.dA, '.-', 'Color', C.s1, 'LineWidth', 1.0, 'MarkerSize', 6);
    panel(5,3,'Angular velocity \omega_y, deg/s  (IMU gyro)');
    plot(FL.t, FL.wy_deg, '.-', 'Color', C.s7, 'LineWidth', 1.0, 'MarkerSize', 6);
    panel(5,4,'Specific impulse, s  (IMU thrust / Eq. 2 mass flow)');
    plot(FL.t, FL.Isp, '.-', 'Color', C.s3, 'LineWidth', 1.0, 'MarkerSize', 6); plot(tl, [290 290], ':', 'Color', C.ref); ylim([0 500]);
    panel(5,5,'Thrust, N');
    plot(FL.t_pc, FL.F_pc, 'Color', C.muted, 'LineWidth', 1.0);
    plot(FL.t, FL.F, '.-', 'Color', C.alert, 'LineWidth', 1.2, 'MarkerSize', 7);
    plot(tl, [518 518], ':', 'Color', C.ref);
    leg({'F_{rde}(p_{c,rde}), Eqs. 7-8','F_{rde}(\Deltaa_y), IMU','paper mean 518 N'}, []);
    xlabel('Time from ignition, s');
    axs = findobj(f, 'Type', 'axes'); for i = 1:numel(axs), xlim(axs(i), tl); end
    save_png(f, fullfile(pd, 'fig13_flight_imu.png'));
end
end

%% ======================================================================================
function a = panel(n, i, ttl)
% fixed plot-area layout (identical width for every panel, legends sit in the right margin)
C = rde_colors();
top = 0.94; bot = 0.06; gap = 0.30;            % gap as a fraction of one panel height
h = (top - bot) / (n + (n-1)*gap);
y = top - i*h - (i-1)*gap*h;
a = axes('Position', [0.09 y 0.70 h]); hold(a, 'on'); box(a, 'on'); grid(a, 'on');
set(a, 'Color', 'w', 'FontSize', 8, 'XColor', C.muted, 'YColor', C.muted, 'GridColor', C.grid, 'GridAlpha', 1, 'LineWidth', 0.6);
title(a, ttl, 'FontSize', 9, 'FontWeight', 'normal', 'Color', C.text);
end

function refdots(t, v, C)
k = ~isnan(v);
plot(t(k), v(k), '.', 'Color', C.ref, 'MarkerSize', 4);
end

function leg(names, ref)
if ~isempty(ref), names{end+1} = 'paper (digitised)'; end
a = gca; pa = a.Position;
l = legend(a, names, 'Location', 'none', 'FontSize', 7, 'Box', 'off');
try, l.AutoUpdate = 'off'; catch, end
l.Units = 'normalized'; lp = l.Position;
l.Position = [0.80 pa(2) + pa(4) - lp(4) lp(3) lp(4)];
a.Position = pa;
try, l.ItemTokenSize = [14 8]; catch, end
end

function shade(a, t, burn, C)
if ~any(burn), return; end
yl = ylim(a); t0 = t(find(burn,1)); t1 = t(find(burn,1,'last'));
p = patch(a, [t0 t1 t1 t0], [yl(1) yl(1) yl(2) yl(2)], C.band, 'EdgeColor', 'none', 'HandleVisibility', 'off');
uistack_bottom(a, p); ylim(a, yl);
end

function uistack_bottom(a, p)
ch = allchild(a); ch = [ch(ch ~= p); p]; set(a, 'Children', ch);
end

function save_png(f, file)
% print at the requested size (a figure taller than the screen gets clamped by the OS otherwise)
sz = f.UserData;
if isnumeric(sz) && numel(sz) == 2
    set(f, 'PaperUnits', 'inches', 'PaperPositionMode', 'manual', 'PaperPosition', [0 0 sz/100], 'PaperSize', sz/100);
else
    set(f, 'PaperPositionMode', 'auto');
end
print(f, file, '-dpng', '-r150');
close(f);
end

function s = local_mode(R)
s = 'rocket timer (paper)';
if isfield(R.S, 'ign_mode') && R.S.ign_mode > 0.5, s = 'MCU via PDU (hardware option)'; end
end

function f = local_fig(varargin)
% light theme regardless of the MATLAB desktop theme
f = figure('Visible','off','Color','w',varargin{:});
k = find(strcmpi(varargin, 'Position'), 1);
if ~isempty(k), f.UserData = varargin{k+1}(3:4); end
try, f.Theme = 'light'; catch, end
end
