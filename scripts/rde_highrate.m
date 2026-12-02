function H = rde_highrate(R, P, outdir, doplots)
%RDE_HIGHRATE  Process the fast stream (p_cf,rde, a_c,rde at 102.4 kHz) as Goto 2023 Sec. III.C did.
%
%   The signals come from the model itself (DAQ FastField > Transducers > AntiAlias > ADC >
%   Telemetry), for the whole burn. This function only analyses them:
%   - PCM/RATS record: 0.5 s from 0.7 s after ignition (record flag set by the Telemetry block)
%   - Fig. 11: waveform over the record and a 20 ms close-up starting 0.16 s into the record
%   - Fig. 12: spectra of 0.32 s blocks (2^15 samples) at the start and end of the record, and of
%     the 20 ms close-up (2048 samples); p_cf as an amplitude spectrum [kPa], a_c as a PSD [G^2/Hz]
%   - beyond the paper: the dominant frequency tracked through the whole burn (mode switch)
%   Writes highrate.mat and pcm_rats_record.csv (the record as the paper had it).
if nargin < 4, doplots = true; end
hr = R.hr; fs = P.fs_high;
H.fs = fs;
H.summary = 'High-rate: no fast data (no combustion).';
H.f_peak_window = NaN; H.f2_window = NaN; H.A_peak = NaN; H.A2 = NaN;
H.ac_rms = NaN; H.ac_peak_closeup = NaN; H.pcf_pp_closeup = NaN; H.pcf_mean0 = NaN; H.pcf_mean1 = NaN; H.f_track = []; H.t_track = []; H.t_switch = NaN;
if isempty(hr.t) || ~any(hr.rec)
    save(fullfile(outdir,'highrate.mat'), 'H', '-v7'); return
end
H.t = hr.t; H.p_cf = hr.p_cf; H.a_c = hr.a_c; H.rec = hr.rec;
i0 = find(hr.rec, 1); i1 = find(hr.rec, 1, 'last');
H.win = [hr.t(i0) hr.t(i1)] - R.t_ign;
n = 2^15; nz = 2048;
blk = {i0 + (0:n-1), i1 - n + 1 + (0:n-1), i0 + round(0.16*fs) + (0:nz-1)};
names = {'first 0.32 s','last 0.32 s','20 ms close-up'};
for b = 1:3
    idx = blk{b}; idx = idx(idx >= 1 & idx <= numel(hr.t));
    [F, Ap, Pa] = local_spec(hr.p_cf(idx), hr.a_c(idx), fs);
    H.spec(b).name = names{b}; H.spec(b).f = F; H.spec(b).p_amp = Ap; H.spec(b).a_psd = Pa;
    H.spec(b).t0 = hr.t(idx(1)) - R.t_ign;
end
% detonation frequency: highest peak 5-30 kHz in the first 0.32 s block (as Fig. 12a); 2nd harmonic
S1 = H.spec(1);
[H.f_peak_window, H.A_peak] = local_peak(S1.f, S1.p_amp, 5e3, 30e3);
[H.f2_window, H.A2] = local_peak(S1.f, S1.p_amp, 1.6*H.f_peak_window, 2.4*H.f_peak_window);
k = hr.rec;
H.ac_rms = sqrt(mean(hr.a_c(k).^2));
kz = blk{3}(blk{3} <= numel(hr.t));
H.ac_peak_closeup = max(abs(hr.a_c(kz)));
H.pcf_pp_closeup = max(hr.p_cf(kz)) - min(hr.p_cf(kz));
n50 = round(0.05*fs);
H.pcf_mean0 = mean(hr.p_cf(i0:i0+n50-1)); H.pcf_mean1 = mean(hr.p_cf(i1-n50+1:i1));
% whole-burn tracking (beyond the paper's 0.5 s record)
nt = 4096; hop = 2048; m = floor((numel(hr.t) - nt)/hop);
H.t_track = zeros(m,1); H.f_track = zeros(m,1);
w = local_hann(nt);
Fq = (0:nt-1)'*fs/nt;
for j = 1:m
    idx = (j-1)*hop + (1:nt);
    X = abs(fft(hr.p_cf(idx).*w));
    sel = Fq >= 5e3 & Fq <= 30e3; Fs_ = Fq(sel); Xs = X(sel);
    [am, ii] = max(Xs); fj = Fs_(ii);
    % if the peak is a 2nd harmonic (strong secondary pressure peak), report the fundamental
    sub = abs(Fq - fj/2) <= 0.03*fj/2;
    if fj/2 >= 5e3 && max(X(sub)) > 0.25*am, fj = fj/2; end
    H.f_track(j) = fj; H.t_track(j) = hr.t(idx(nt/2)) - R.t_ign;
end
% mode switch seen in the data: frequency drops below the midpoint of the two modes for 5 blocks
fmid = 0.5*(P.v_det3*3 + P.v_det2*2)/(2*pi*P.r_c);
bt = R.t(R.comb(:,1) > 0.5) - R.t_ign;
if isempty(bt), bt = [inf; -inf]; end                 % no combustion: no mode switch to find
inb = H.t_track > bt(1) + 0.2 & H.t_track < bt(end) - 0.2;
lo = H.f_track < fmid & inb; hi = H.f_track >= fmid & inb; H.t_switch = NaN;
for j = 1:numel(lo)-4
    if all(lo(j:j+4)) && any(hi(1:j)), H.t_switch = H.t_track(j); break, end
end
H.summary = sprintf(['High-rate (PCM/RATS record %.2f-%.2f s after ignition): peak %.2f kHz (%.1f kPa), ' ...
    'second peak %.2f kHz (%.1f kPa); a_c rms %.0f G, close-up peak %.0f G'], H.win(1), H.win(2), ...
    H.f_peak_window/1e3, H.A_peak/1e3, H.f2_window/1e3, H.A2/1e3, H.ac_rms, H.ac_peak_closeup);
% the record as the paper had it
T = [hr.t(k) hr.t(k)-R.t_ign hr.p_cf(k)/1e3 hr.a_c(k)];
fid = fopen(fullfile(outdir,'pcm_rats_record.csv'),'w');
fprintf(fid,'t_sim [s],t_from_ignition [s],p_cf_rde [kPa],a_c_rde [G]\n'); fclose(fid);
dlmwrite(fullfile(outdir,'pcm_rats_record.csv'), T, '-append', 'precision', '%.7g'); %#ok<DLMWT>
save(fullfile(outdir,'highrate.mat'), 'H', '-v7');
if doplots
    rde_plot_highrate(H, R, outdir);
end
end

function [F, Ap, Pa] = local_spec(p, a, fs)
m = numel(p); w = local_hann(m);
x = (0:m-1)'; p = p - polyval(polyfit(x, p, 1), x); a = a - mean(a);   % remove the mean / drift
Ap = abs(fft(p.*w))/sum(w)*2;                       % amplitude spectrum [Pa]
Pa = abs(fft(a.*w)).^2/(fs*sum(w.^2))*2;            % one-sided PSD [G^2/Hz]
F = (0:m-1)'*fs/m; h = F <= fs/2;
F = F(h); Ap = Ap(h); Pa = Pa(h);
end

function [fpk, apk] = local_peak(F, A, flo, fhi)
m = F >= flo & F <= fhi;
if ~any(m), fpk = NaN; apk = NaN; return, end
Fm = F(m); Am = A(m); [apk, i] = max(Am); fpk = Fm(i);
end

function w = local_hann(n)
w = 0.5 - 0.5*cos(2*pi*(0:n-1)'/(n-1));
end
