function [meas, pcf_q, acc_q, st] = rde_adc_step(w, pcf_w, acc_w, st, P)
%RDE_ADC_STEP  Sample/hold and ADC for one frame.
%   Low-speed channels: the filtered signal is sampled at the end of the frame (819.2 Hz),
%   electrical noise added, clipped to the channel range and quantised (P.ch.bits).
%   Fast channels: each 102.4 kHz sample is converted (bipolar range, P.fast.bits).
nf = P.daq.nf; nc = P.ch.n;
[g, st.rng] = rde_rng(st.rng, 'n');
x = w(end, :)';
pcf_q = pcf_w; acc_q = acc_w;
if P.ch.realistic > 0.5
    x = x + P.ch.noise(:) .* g(1:nc);
    pcf_q = pcf_q + P.fast.noise_p * g(nc+1:nc+nf);
    acc_q = acc_q + P.fast.noise_a * g(nc+nf+1:nc+2*nf);
end
meas = zeros(nc, 1);
for k = 1:nc
    vk = min(max(x(k), P.ch.lo(k)), P.ch.FS(k));
    lsb = (P.ch.FS(k) - P.ch.lo(k)) / 2^P.ch.bits(k);
    meas(k) = P.ch.lo(k) + round((vk - P.ch.lo(k))/lsb)*lsb;
end
lp = 2*P.fast.FS_p / 2^P.fast.bits;
pcf_q = round(min(max(pcf_q, -P.fast.FS_p), P.fast.FS_p) / lp) * lp;
la = 2*P.fast.FS_a / 2^P.fast.bits;
acc_q = round(min(max(acc_q, -P.fast.FS_a), P.fast.FS_a) / la) * la;
end
