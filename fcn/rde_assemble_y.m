function y = rde_assemble_y(p_tf, p_to, pt_f, pt_o, T_f, T_o, mdot_f, mdot_o, e, Twc, TCc, TCt, p_act, x_f, x_o, xc, p_n, pb)
%RDE_ASSEMBLE_Y  Physical signal vector (order: rde_signal_names('phys')).
y = zeros(41,1);
y(1) = p_tf;  y(2) = p_to;  y(3) = pt_f;  y(4) = pt_o;  y(5) = T_f;  y(6) = T_o;
y(7) = mdot_f; y(8) = mdot_o; y(9) = e.mdot_t; y(10) = e.phi;
y(11) = e.pple_f1; y(12) = e.pple_f2; y(13) = e.pple_o;
y(14) = e.pc; y(15) = e.pth; y(16) = e.F; y(17) = e.Isp; y(18) = e.CF; y(19) = e.sep;
y(20) = e.q_c; y(21) = e.q_t; y(22) = Twc(1); y(23) = TCc; y(24) = TCt;
y(25) = p_act; y(26) = x_f; y(27) = x_o; y(28:35) = xc;
y(36) = e.G; y(37) = e.T_ad; y(38) = e.gam; y(39) = e.cstar; y(40) = p_n; y(41) = pb;
end
