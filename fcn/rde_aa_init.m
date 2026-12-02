function st = rde_aa_init(P)
%RDE_AA_INIT  State of the anti-alias filter stage (rde_aa_step).
st.init = 0;
st.zi = zeros(2, P.ch.n);
st.zp = zeros(2, 2);      % p_cf: two cascaded biquads
st.za = zeros(2, 2);      % a_c
end
