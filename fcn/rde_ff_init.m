function st = rde_ff_init(P)
%RDE_FF_INIT  State of the fast pressure field (rde_ff_step).
st.init  = 0;
st.yp    = zeros(41,1);
st.phi   = zeros(4,1);           % wave positions [rad], measured along the direction of travel
st.N     = 0;
st.dir   = 0;
st.vj    = 0;                    % velocity-jitter filter state
st.sj    = zeros(4,1);           % spacing jitter [rad]
st.aj    = zeros(4,1);           % amplitude jitter [-]
st.lf    = zeros(6,1);           % low-frequency unsteadiness filter states (common + 5 taps)
st.plast = 0;                    % last p_cf sample (for dp/dt)
nf = P.daq.nf;
st.rng_lf = rde_rng_init(P.ff.seed + 101, 2*6*nf);
st.rng_v  = rde_rng_init(P.ff.seed + 202, 2*nf);
st.rng_j  = rde_rng_init(P.ff.seed + 303, 2*8*nf);
st.rng_b  = rde_rng_init(P.ff.seed + 606, 2*3*nf);   % broadband (nf) + hump (2 x nf)
st.hz     = zeros(2,1);          % hump complex AR state (re, im)
st.hph    = 0;                   % hump carrier phase
end
