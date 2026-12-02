function [tapP, pcf, vib, st] = rde_ff_step(y, c, st, P)
%RDE_FF_STEP  Fast pressure field for one 819.2 Hz frame (Phase 3, runs for the whole burn).
%   tapP  nf x 5 absolute pressure at the low-speed taps [pc(z=5) pth(z=66) ple_f1 ple_f2 ple_o],
%         at 102.4 kHz (nf = 125 samples, the last at the current time step)
%   pcf   no x 1 absolute pressure at the fast gauge p_cf,rde (z = 10 mm) at 409.6 kHz (no = 500)
%   vib   no x 1 dp/dt of the detonation wave train [Pa/s] (drives the wall vibration a_c,rde)
%
%   Mean pressures come from the plant (y), interpolated across the frame. On top of them:
%   - detonation waves: N waves (rde_combustion_step: 3 at 1463 m/s +dir, 2 at 1614 m/s -dir)
%     travelling round the channel, each with the shape of rde_wave_shape, with velocity,
%     spacing and amplitude jitter; each tap sees them at its own azimuth;
%   - band-limited low-frequency combustion unsteadiness (common + per tap);
%   - at the fast gauge only: irregular broadband fluctuation and the 15-18 kHz hump of Fig. 12.
%   Inputs: y physical signals, c = [burn N v f dir], P.ff, P.daq.
F = P.ff; nf = P.daq.nf; os = P.daq.os; no = P.daq.no;
dtf = P.daq.dtf; dto = P.daq.dto;
if st.init < 0.5
    st.yp = y; st.init = 1; st.plast = 0;
end
wo = (1:no)' / no;  wf = (1:nf)' / nf;
pc_o = st.yp(14) + (y(14) - st.yp(14)) * wo;
src = [14 15 11 12 13];
meanTap = zeros(nf, 5);
for j = 1:5
    meanTap(:,j) = st.yp(src(j)) + (y(src(j)) - st.yp(src(j))) * wf;
end
burn = c(1) > 0.5;
N = round(c(2)); v = c(3); dir = c(5);

%% low-frequency unsteadiness (unit-variance AR(1) processes at 102.4 kHz)
[g, st.rng_lf] = rde_rng(st.rng_lf, 'n');
G = reshape(g, nf, 6);
a_lf = exp(-2*pi*F.f_lf*dtf); b_lf = sqrt(1 - a_lf^2);
lf = zeros(nf, 6);
for j = 1:6
    [lf(:,j), zf] = filter(b_lf, [1 -a_lf], G(:,j), st.lf(j));
    st.lf(j) = zf(1);
end
lfTap = zeros(nf, 5);
lf_o = zeros(no, 1);
if burn
    pcf_f = meanTap(:,1);
    for j = 1:5
        lfTap(:,j) = pcf_f .* (F.lf_c*F.lf_gain(j)*lf(:,1) + F.lf_ind(j)*lf(:,1+j));
    end
    tmp = repmat(lf(:,1)', os, 1);
    lf_o = pc_o .* (F.lf_c * tmp(:));
end

%% detonation waves
det_o = zeros(no, 1); detTap = zeros(nf, 5);
[gv, st.rng_v] = rde_rng(st.rng_v, 'n');
a_v = exp(-dtf/F.tau_v); b_v = F.sig_v*sqrt(1 - a_v^2);
[vj, zv] = filter(b_v, [1 -a_v], gv, st.vj); st.vj = zv(1);
[gj, st.rng_j] = rde_rng(st.rng_j, 'n');      % 8 x nf: spacing (4) and amplitude (4) jitter
GJ = reshape(gj, nf, 8);
if burn && N >= 1 && N <= 4 && v > 0
    if N ~= st.N || dir ~= st.dir
        for k = 1:N, st.phi(k) = st.phi(1) + 2*pi*(k-1)/N; end
        st.sj(:) = 0; st.aj(:) = 0;
    end
    Om = v / P.r_c;
    tmp = repmat(vj', os, 1);
    dphi = cumsum(Om * (1 + tmp(:))) * dto;
    a_s = exp(-dtf/F.tau_s); a_a = exp(-dtf/F.tau_a);
    A_o = F.A1_ref * (pc_o / F.pc_ref) / F.snorm(N);
    io = (os:os:no)';
    for k = 1:N
        [sjk, ~] = filter(F.sig_s*sqrt(1 - a_s^2), [1 -a_s], GJ(:,k), a_s*st.sj(k));
        [ajk, ~] = filter(F.sig_a*sqrt(1 - a_a^2), [1 -a_a], GJ(:,4+k), a_a*st.aj(k));
        phk = st.phi(k) + dphi + local_up(sjk, os);
        amp = 1 + local_up(ajk, os);
        d = mod(phk - dir*F.pcf_alpha, 2*pi);
        det_o = det_o + amp .* rde_wave_shape(d, N, F);
        for j = 1:5
            d = mod(phk(io) - dir*F.tap_alpha(j), 2*pi);
            detTap(:,j) = detTap(:,j) + amp(io) .* rde_wave_shape(d, N, F);
        end
        st.sj(k) = sjk(end); st.aj(k) = ajk(end);
    end
    det_o = A_o .* (det_o - F.smean(N));
    A_f = A_o(io);
    for j = 1:5
        detTap(:,j) = F.tap_gain(j) * A_f .* (detTap(:,j) - F.smean(N));
    end
    for k = 1:N, st.phi(k) = mod(st.phi(k) + dphi(end), 2*pi); end
    st.N = N; st.dir = dir;
else
    st.N = 0; st.dir = 0;
end

%% irregular fluctuation at the fast gauge (broadband + hump), generated at 102.4 kHz, held x4
[gb, st.rng_b] = rde_rng(st.rng_b, 'n');
bb_o = zeros(no, 1);
if burn
    sc = pc_o / F.pc_ref;
    tmp = repmat(gb(1:nf)', os, 1);
    bb_o = F.bb_rms * sc .* tmp(:);
    a_h = exp(-pi*F.hump_bw*dtf); b_h = sqrt(1 - a_h^2);
    [zr, z1] = filter(b_h, [1 -a_h], gb(nf+1:2*nf), st.hz(1));
    [zi, z2] = filter(b_h, [1 -a_h], gb(2*nf+1:3*nf), st.hz(2));
    st.hz = [z1(1); z2(1)];
    tr_ = repmat(zr', os, 1); ti_ = repmat(zi', os, 1);
    ph = st.hph + 2*pi*F.hump_f0*dto*(1:no)';
    bb_o = bb_o + F.hump_rms * sc .* (tr_(:).*cos(ph) - ti_(:).*sin(ph));
    st.hph = mod(ph(end), 2*pi);
end

tapP = meanTap + detTap + lfTap;
pcf  = pc_o + det_o + lf_o + bb_o;
vib  = diff([st.plast; det_o]) / dto;
st.plast = det_o(end);
st.yp = y;
end

function y = local_up(x, os)
% 102.4 kHz -> 409.6 kHz by holding each sample os times
t = repmat(x', os, 1);
y = t(:);
end
