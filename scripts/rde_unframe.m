function H = rde_unframe(t, pcm, P)
%RDE_UNFRAME  Turn the logged PCM frames (one row per 819.2 Hz frame: 125 p_cf, 125 a_c, record
%   flag, p_c) into continuous 102.4 kHz series. Sample j of the frame logged at t(k) belongs to
%   t(k) - Ts_daq + j/fs. Only frames from the first to the last non-zero p_cf frame are kept.
nf = P.daq.nf;
H.fs = P.fs_high;
nz = any(pcm(:,1:nf) ~= 0, 2);
k0 = find(nz, 1); k1 = find(nz, 1, 'last');
if isempty(k0)
    H.t = []; H.p_cf = []; H.a_c = []; H.rec = []; return
end
k = (k0:k1)';
tt = t(k)' - P.Ts_daq + (1:nf)'/H.fs;           % nf x nk
H.t    = tt(:);
p = pcm(k, 1:nf)';       H.p_cf = p(:);
a = pcm(k, nf+1:2*nf)';  H.a_c  = a(:);
r = repmat(pcm(k, 2*nf+1)', nf, 1); H.rec = r(:) > 0.5;
end
