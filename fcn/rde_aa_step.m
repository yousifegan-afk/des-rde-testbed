function [w, pcf_w, acc_w, st] = rde_aa_step(v, pcf_v, acc_v, st, P)
%RDE_AA_STEP  Anti-alias filters for one frame.
%   Low-speed channels: 2nd-order Butterworth per channel at 102.4 kHz (P.ch.aa_fc) ahead of the
%   819.2 Hz sample/hold. Fast channels: 4th-order Butterworth (P.fast.aa_fc) at 409.6 kHz, then
%   decimation by 4 to the 102.4 kHz recording rate.
nf = P.daq.nf; nc = P.ch.n; os = P.daq.os; no = P.daq.no;
w = zeros(nf, nc);
for k = 1:nc
    b = P.ch.aa_b(k,:); a = P.ch.aa_a(k,:);
    if st.init < 0.5
        z2 = (b(3) - a(3)) * v(1,k);
        st.zi(:,k) = [(b(2) - a(2)) * v(1,k) + z2; z2];
    end
    [w(:,k), zf] = filter(b, a, v(:,k), st.zi(:,k));
    st.zi(:,k) = zf;
end
x = pcf_v; z = acc_v;
for i = 1:2
    [x, zf] = filter(P.fast.aa_b(i,:), P.fast.aa_a(i,:), x, st.zp(:,i)); st.zp(:,i) = zf;
    [z, zf] = filter(P.fast.aa_b(i,:), P.fast.aa_a(i,:), z, st.za(:,i)); st.za(:,i) = zf;
end
io = (os:os:no)';
pcf_w = x(io); acc_w = z(io);
st.init = 1;
end
