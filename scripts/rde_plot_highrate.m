function rde_plot_highrate(H, R, outdir)
%RDE_PLOT_HIGHRATE  Goto 2023 Figs. 11-12 from the modelled fast stream, plus a whole-burn
%   frequency track (beyond the paper's 0.5 s record).
pd = fullfile(outdir, 'plots'); if ~exist(pd, 'dir'), mkdir(pd); end
C = rde_colors();
k = H.rec; t0 = H.t(find(k,1));
%% Fig. 11: waveform over the record (a) and 20 ms close-up (b); left p_cf, right a_c
f = local_fig('Position',[50 50 1100 650]);
tt = H.t(k) - t0;
ax = sub(2,2,1,C); plot(ax, tt, H.p_cf(k)/1e3, 'Color', C.s1, 'LineWidth', 0.4);
title(ax, sprintf('a) p_{cf,rde}, kPa   (record %.2f-%.2f s after ignition)', H.win), 'FontSize', 9, 'FontWeight', 'normal');
z0 = H.spec(3).t0 + R.t_ign;
plot(ax, (z0 - t0)*[1 1], ylim(ax), '--', 'Color', C.alert); plot(ax, (z0 + 0.02 - t0)*[1 1], ylim(ax), '--', 'Color', C.alert);
ax = sub(2,2,2,C); plot(ax, tt, H.a_c(k), 'Color', C.s7, 'LineWidth', 0.4);
title(ax, 'a) a_{c,rde}, G', 'FontSize', 9, 'FontWeight', 'normal');
% Fig. 11b shows the first 500 us of the 20 ms segment, one dot per 102.4 kHz sample
kz = H.t >= z0 - 1e-9 & H.t < z0 + 500e-6;
tz = (H.t(kz) - z0)*1e6;
pz = H.p_cf(kz); pz = pz - mean(H.p_cf(H.t >= z0 & H.t < z0 + 0.02));
ax = sub(2,2,3,C); plot(ax, tz, pz/1e3, '.-', 'Color', C.s1, 'LineWidth', 0.5, 'MarkerSize', 9);
xlabel(ax, '\mus from segment start'); title(ax, 'b) close-up, first 500 \mus of the 20 ms segment, kPa (mean removed)', 'FontSize', 9, 'FontWeight', 'normal');
ax = sub(2,2,4,C); plot(ax, tz, H.a_c(kz), '.-', 'Color', C.s7, 'LineWidth', 0.5, 'MarkerSize', 9);
xlabel(ax, '\mus from segment start'); title(ax, 'b) close-up, G', 'FontSize', 9, 'FontWeight', 'normal');
xlabel(subplot(2,2,1), 's from record start'); xlabel(subplot(2,2,2), 's from record start');
save_png(f, fullfile(pd, 'fig11_highrate_waveform.png'));
%% Fig. 12: spectra (a) first 0.32 s, (b) last 0.32 s, (c) 20 ms close-up
f = local_fig('Position',[50 50 1100 850]);
lab = {'a','b','c'};
for b = 1:3
    S = H.spec(b);
    ax = sub(3,2,2*b-1,C); plot(ax, S.f/1e3, S.p_amp/1e3, 'Color', C.s1, 'LineWidth', 0.6);
    xlim(ax, [0 50]); ylabel(ax, 'kPa'); ylim(ax, [0 max(5, 1.15*max(S.p_amp(S.f > 2e3))/1e3)]);
    title(ax, sprintf('%s) p_{cf,rde} amplitude, %s', lab{b}, S.name), 'FontSize', 9, 'FontWeight', 'normal');
    ax = sub(3,2,2*b,C); set(ax, 'XScale', 'log', 'YScale', 'log');
    h = S.f >= 10; plot(ax, S.f(h), S.a_psd(h), 'Color', C.s7, 'LineWidth', 0.6);
    xlim(ax, [10 1e5]); ylim(ax, [1e-1 1e3]); ylabel(ax, 'G^2/Hz');
    title(ax, sprintf('%s) a_{c,rde} PSD, %s', lab{b}, S.name), 'FontSize', 9, 'FontWeight', 'normal');
end
xlabel(subplot(3,2,5), 'frequency, kHz'); xlabel(subplot(3,2,6), 'frequency, Hz');
save_png(f, fullfile(pd, 'fig12_highrate_spectra.png'));
%% whole burn: dominant frequency from the p_cf data vs the model's wave mode
if ~any(R.comb(:,1) > 0.5), return, end
f = local_fig('Position',[50 50 1000 420]);
ax = sub(1,1,1,C);
yl = [0 30];
hp = patch(ax, [H.win(1) H.win(2) H.win(2) H.win(1)], [yl(1) yl(1) yl(2) yl(2)], C.band, 'EdgeColor', 'none');
h1 = plot(ax, H.t_track, H.f_track/1e3, '.', 'Color', C.s1, 'MarkerSize', 6);
tr = R.t - R.t_ign; b = R.comb(:,1) > 0.5;
h2 = plot(ax, tr(b), R.comb(b,4)/1e3, '-', 'Color', C.s2, 'LineWidth', 1.0);
ylim(ax, yl); xlim(ax, [tr(find(b,1)) - 1, tr(find(b,1,'last')) + 1]);
if ~isnan(H.t_switch), plot(ax, H.t_switch*[1 1], yl, ':', 'Color', C.muted); end
legend(ax, [h1 h2 hp], {'fundamental of the p_{cf} spectrum (4096-sample blocks)','N v_{det}/(2\pi r_c), model wave mode','paper record window'}, ...
    'Location', 'southwest', 'FontSize', 8, 'Box', 'off');
xlabel(ax, 'Time from ignition, s'); ylabel(ax, 'kHz');
title(ax, 'Detonation frequency through the whole burn (beyond the paper''s 0.5 s record)', 'FontSize', 9, 'FontWeight', 'normal');
save_png(f, fullfile(pd, 'highrate_frequency_track.png'));
end

function ax = sub(n, m, i, C)
ax = subplot(n, m, i); hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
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
