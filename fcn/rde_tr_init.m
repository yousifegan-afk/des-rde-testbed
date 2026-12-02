function st = rde_tr_init(P)
%RDE_TR_INIT  State of the transducer stage (rde_tr_step): filter states and static errors.
nc = P.ch.n;
st.init = 0;
st.zi = zeros(2, nc);
st.off = zeros(nc, 1);
s = rde_rng_init(P.ch.seed, nc);
[u, ~] = rde_rng(s, 'u');
for k = 1:nc
    st.off(k) = (2*u(k) - 1) * 0.5 * P.ch.err(k);      % static error, within half the error band
end
st.hp_zi = 0;
st.acc_zi = zeros(2,1);
st.frozen = -1;
st.p0 = -1;
st.th = zeros(2,1);
end
