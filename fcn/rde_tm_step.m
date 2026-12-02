function [smt, pcm, st] = rde_tm_step(meas, pcf_q, acc_q, imu, ctrl, t, st, P)
%RDE_TM_STEP  Telemetry framing for one 819.2 Hz frame  [G23 Sec. II, Fig. 4].
%   smt (22) = SMT stream: 14 low-speed channels (rde_signal_names('meas')), IMU words
%              [ax ay az wx wy wz] (10 Hz, held), frame counter, IMU-update flag
%   pcm (252) = PCM / RATS stream: 125 samples p_cf,rde [Pa], 125 samples a_c,rde [G],
%              record flag (1 inside the 0.7-1.2 s after-ignition window the paper recorded),
%              p_c,rde [Pa] (Fig. 4 routes p_c,rde to PCM as well)
%   Ground test only (P.tm.ground_tc): the temperature channels (P.tm.tc_ch) reach the record
%   through a path that holds each value for P.tm.tc_hold and lags by P.tm.tc_delay (the stairs
%   of Fig. 9b).
%   Ignition time for the record window = rising edge of the ignition-A command (ctrl(8)).
st.frame = st.frame + 1;
ch = meas;
if P.tm.ground_tc > 0.5
    tc = P.tm.tc_ch;
    st.wr = mod(st.wr, P.tm.nbuf) + 1;
    st.buf(st.wr, :) = meas(tc)';
    st.nfill = min(st.nfill + 1, P.tm.nbuf);
    nd = round(P.tm.tc_delay / P.Ts_daq);
    if st.nfill > nd
        rd = mod(st.wr - 1 - nd, P.tm.nbuf) + 1;
    else
        rd = mod(st.wr - st.nfill, P.tm.nbuf) + 1;      % oldest sample available
    end
    if st.first > 0.5
        st.held = st.buf(rd, :)'; st.first = 0;
    end
    if t >= st.tnext - 1e-9
        st.held = st.buf(rd, :)';
        st.tnext = st.tnext + P.tm.tc_hold;
    end
    ch(tc) = st.held;
end
ignA = ctrl(8) > 0.5;
if ignA && st.prevA < 0.5 && st.t_ign < 0
    st.t_ign = t;
end
st.prevA = double(ignA);
rec = 0;
if st.t_ign >= 0
    tr = t - st.t_ign;
    rec = double(tr >= P.tm.rec_t0 - 1e-9 && tr < P.tm.rec_t0 + P.tm.rec_len - 1e-9);
end
smt = [ch; imu(1:6); st.frame; imu(7)];
pcm = [pcf_q; acc_q; rec; meas(8)];
end
