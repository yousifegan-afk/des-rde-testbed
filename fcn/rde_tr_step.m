function [v, pcf_v, acc_v, st] = rde_tr_step(u, pcf, vib, t, fa, burn, st, P, F)
%RDE_TR_STEP  Transducers for one frame.
%   Low-speed channels: element response (P.ch.tr_tau), static error (fixed offset within the
%   quoted error band), and the chamber-pressure transducer faults of the fault scenarios.
%   p_cf,rde (PCB 113B26): AC-coupled (discharge time constant P.fast.dtc), output = fluctuation,
%   plus a thermal-shock error: while burning, the output drifts towards -th_K x (pressure rise
%   since ignition) through two first-order lags th_tau (diaphragm heating), [fit, Fig. 11a].
%   a_c,rde (PCB M353B18): wall radial acceleration K_acc * dp/dt through the sensor's mounted
%   resonance (P.fast.acc_fr, Q).  Units: Pa, K, G.
nf = P.daq.nf; nc = P.ch.n;
v = zeros(nf, nc);
for k = 1:nc
    b = P.ch.tr_b(k,:); a = P.ch.tr_a(k,:);
    if st.init < 0.5
        z2 = (b(3) - a(3)) * u(1,k);
        st.zi(:,k) = [(b(2) - a(2)) * u(1,k) + z2; z2];
    end
    [v(:,k), zf] = filter(b, a, u(:,k), st.zi(:,k));
    st.zi(:,k) = zf;
    if P.ch.realistic > 0.5
        v(:,k) = v(:,k) + st.off(k);
    end
end
% chamber pressure transducer faults (channel 8)
if fa > 0.5 && F.enabled > 0.5
    mode = F.sensor_pc_mode;
    if mode == 1
        v(:,8) = 0;
    elseif mode == 2
        v(:,8) = v(:,8) + 0.05e6 * max(t - F.t_fault, 0);
    elseif mode == 3
        if st.frozen < 0, st.frozen = v(end,8); end
        v(:,8) = st.frozen;
    end
end
% fast pressure gauge: AC coupling (first-order high-pass)
ha = P.fast.hp_a;
if st.init < 0.5
    st.hp_zi = -ha * pcf(1);              % output starts at zero
    st.acc_zi = zeros(2,1);
    st.th = zeros(2,1);
end
if burn > 0.5 && st.p0 < 0
    st.p0 = pcf(1);                        % pressure just before ignition
end
[pcf_v, zh] = filter(ha*[1 -1], [1 -ha], pcf, st.hp_zi); st.hp_zi = zh(1);
drv = zeros(size(pcf));
if burn > 0.5, drv = -P.fast.th_K * max(pcf - st.p0, 0); end
at = exp(-P.daq.dto / P.fast.th_tau);
[e1, z1] = filter(1 - at, [1 -at], drv, st.th(1));
[eth, z2] = filter(1 - at, [1 -at], e1, st.th(2));
st.th = [z1(1); z2(1)];
pcf_v = pcf_v + eth;
% vibrometer
[acc_v, za] = filter(P.fast.acc_b, P.fast.acc_a, P.fast.K_acc * vib, st.acc_zi); st.acc_zi = za;
st.init = 1;
end
