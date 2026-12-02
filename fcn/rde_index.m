function I = rde_index(P)
%RDE_INDEX  State-vector layout of the plant model.
%   x = [m_f T_f m_o T_o m_n  valve positions(8)  Tw_chamber(n)  Tw_throat(n)  TC_c TC_th]
n = P.n_cc + P.n_cu;
I.m_f = 1; I.T_f = 2; I.m_o = 3; I.T_o = 4; I.m_n = 5;
I.v   = 6:13;                  % F2a F2b O2a O2b RFa RFb ROa ROb
I.Twc = 14:(13+n);
I.Twt = (14+n):(13+2*n);
I.TCc = 14+2*n;
I.TCt = 15+2*n;
I.nx  = 15+2*n;
end
