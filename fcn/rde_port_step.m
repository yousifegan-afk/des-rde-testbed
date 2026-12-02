function [u, st] = rde_port_step(tapP, y, st, P)
%RDE_PORT_STEP  Sensor ports for one frame: what each sensing element actually sees.
%   Pressure taps: the 2 mm hole and 1/4-inch tube to the transducer act as a 2nd-order
%   (Helmholtz/organ-pipe) system, natural frequency P.ch.fn, damping P.ch.zeta [G23 Sec. II].
%   Gas thermocouples (tank lines, N2 tank): first-order bead lag P.ch.tau.
%   Wall thermocouples: the bead lag is part of the plant wall model (y(23), y(24)), passed through.
%   u = nf x nc frame at 102.4 kHz. Inputs: fast tap pressures (rde_ff_step), plant outputs y.
nf = P.daq.nf; nc = P.ch.n;
if st.init < 0.5
    st.yp = y;
end
wf = (1:nf)' / nf;
u = zeros(nf, nc);
for k = 1:nc
    s = P.ch.src(k);
    if P.ch.tap(k) > 0
        x = tapP(:, P.ch.tap(k));
    elseif s > 0
        x = st.yp(s) + (y(s) - st.yp(s)) * wf;
    else
        x = P.T_amb * ones(nf, 1);       % N2 tank gas temperature: tank is isothermal in the plant
    end
    b = P.ch.port_b(k,:); a = P.ch.port_a(k,:);
    if st.init < 0.5                      % start in steady state
        z2 = (b(3) - a(3)) * x(1);
        st.zi(:,k) = [(b(2) - a(2)) * x(1) + z2; z2];
    end
    [u(:,k), zf] = filter(b, a, x, st.zi(:,k));
    st.zi(:,k) = zf;
end
st.init = 1;
st.yp = y;
end
