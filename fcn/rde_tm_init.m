function st = rde_tm_init(P)
%RDE_TM_INIT  State of the telemetry framing stage (rde_tm_step).
st.frame = 0;
nt = numel(P.tm.tc_ch);
st.buf   = zeros(P.tm.nbuf, nt);   % temperature delay line (ground logging path)
st.wr    = 0;
st.nfill = 0;
st.held  = zeros(nt,1);
st.tnext = P.tm.tc_phase;
st.first = 1;
st.t_ign = -1;
st.prevA = 0;
end
