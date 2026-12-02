function R = rde_simulate_ref(S, P, opts)
%RDE_SIMULATE_REF  Pure-MATLAB reference simulation of the testbed (no Simulink).
%   R = rde_simulate_ref(S, P) runs scenario S with parameters P using the same plant,
%   sensor-chain (DAQ stages), vehicle, combustion, rocket timer, PDU and abort functions as the
%   Simulink model and a MATLAB copy of the sequencer chart. Fixed-step Bogacki-Shampine (ode3) at P.Ts_base, discrete logic at P.Ts_ctrl.
%   Used for back-to-back checks of the Simulink model and for running without Simulink.
%
%   opts.t_stop  override stop time;  opts.log_every  log decimation (default 1 = every ctrl step)
if nargin < 3, opts = struct(); end
if ~isfield(opts,'t_stop'), opts.t_stop = S.t_stop; end
if ~isfield(opts,'log_every'), opts.log_every = 1; end
SEQ = S.seq; L = P.lim;
h = P.Ts_base; nsub = round(P.Ts_ctrl / P.Ts_base);
nstep = floor(opts.t_stop / P.Ts_ctrl);
x = P.x0;
cs = rde_combustion_init(); as = rde_abort_init(); qs = [];
% DAQ chain and vehicle (same functions and order as the Simulink DAQ / Vehicle subsystems)
ffs = rde_ff_init(P); pos = rde_port_init(P); trs = rde_tr_init(P); aas = rde_aa_init(P);
ads = rde_adc_init(P); tms = rde_tm_init(P); ims = rde_imu_init(P); vss = rde_vehicle_init(P);
burn_d = 0; code_d = 0; c_d = zeros(5,1); cpu_d = zeros(13,1); cont_d = 1;
tst = struct('t_trig', -1);
nlog = floor(nstep/opts.log_every) + 1;
R.t = zeros(nlog,1); R.y = zeros(nlog,41); R.meas = zeros(nlog,14); R.imu = zeros(nlog,6);
R.imu_new = zeros(nlog,1); R.veh = zeros(nlog,13); pcmlog = zeros(nlog, 2*P.daq.nf+2);
R.ctrl = zeros(nlog,13); R.comb = zeros(nlog,5); R.avx = zeros(nlog,10); R.cpu = zeros(nlog,13);
il = 0;
for k = 0:nstep
    t = k * P.Ts_ctrl;
    fa = double(P.fault.enabled > 0.5 && t >= P.fault.t_fault);
    % discrete blocks at this tick (same ordering as the Simulink model)
    op = [local_cmd(S.cmd, t); S.ign_mode];
    [tm, tst] = rde_timer_step(op, t, tst, P);
    tm = [tm(1); tm(2); tm(3)*tm(1); tm(4)*tm(1)];              % pyro power supply
    [drv, avx, cont] = rde_pdu_step(cpu_d, tm, op, fa, P, P.fault);   % CPU outputs one step late
    u = [drv(1:7); drv(13); burn_d; fa];
    [~, y] = rde_plant(x, u, P);
    [veh, vss] = rde_vehicle_step(y, c_d, vss, P);
    [tapP, pcf, vib, ffs] = rde_ff_step(y, c_d, ffs, P);
    [uu, pos] = rde_port_step(tapP, y, pos, P);
    [vv, pcf_v, acc_v, trs] = rde_tr_step(uu, pcf, vib, t, fa, c_d(1), trs, P, P.fault);
    [ww, pcf_w, acc_w, aas] = rde_aa_step(vv, pcf_v, acc_v, aas, P);
    [meas, pcf_q, acc_q, ads] = rde_adc_step(ww, pcf_w, acc_w, ads, P);
    [imu, ims] = rde_imu_step(veh, ims, P);
    [smt, pcm, tms] = rde_tm_step(meas, pcf_q, acc_q, imu, drv, t, tms, P);
    [o, qs] = rde_sequencer_ref(t, op, meas, code_d, qs, SEQ, L, P.Ts_ctrl, cont_d);
    [code, as] = rde_abort_step(meas, o.burn_window, o.tb, o.sid, as, L);
    [c, cs] = rde_combustion_step(drv(8), drv(9), y, fa, cs, P, P.fault);
    cpu = [o.vcmd; o.ignA; o.ignB; o.sid; o.abort; o.burn_window; o.act];
    if mod(k, opts.log_every) == 0
        il = il + 1;
        R.t(il) = t; R.y(il,:) = y'; R.meas(il,:) = smt(1:14)'; R.imu(il,:) = smt(15:20)';
        R.imu_new(il) = smt(22); R.veh(il,:) = veh'; pcmlog(il,:) = pcm';
        R.ctrl(il,:) = drv'; R.cpu(il,:) = cpu'; R.avx(il,:) = avx';
        R.comb(il,:) = c';
    end
    % unit delays feeding the plant
    burn_d = c(1); code_d = code; c_d = c; cpu_d = cpu; cont_d = cont;
    % integrate plant over one controller step (inputs held, as the Simulink plant sees them)
    u = [drv(1:7); drv(13); burn_d; fa];
    for j = 1:nsub
        k1 = rde_plant(x, u, P);
        k2 = rde_plant(x + 0.5*h*k1, u, P);
        k3 = rde_plant(x + 0.75*h*k2, u, P);
        x = x + h*(2*k1 + 3*k2 + 4*k3)/9;
    end
end
R.t = R.t(1:il); R.y = R.y(1:il,:); R.meas = R.meas(1:il,:); R.ctrl = R.ctrl(1:il,:); R.comb = R.comb(1:il,:);
R.imu = R.imu(1:il,:); R.imu_new = R.imu_new(1:il); R.veh = R.veh(1:il,:);
R.avx = R.avx(1:il,:); R.cpu = R.cpu(1:il,:);
if opts.log_every == 1
    R.hr = rde_unframe(R.t, pcmlog(1:il,:), P);
else
    R.hr = struct('t', [], 'p_cf', [], 'a_c', [], 'rec', [], 'fs', P.fs_high);
end
R.x_end = x;
end

function op = local_cmd(C, t)
i = find(C(:,1) <= t + 1e-12, 1, 'last');
if isempty(i), i = 1; end
op = C(i, 2:end)';
end
