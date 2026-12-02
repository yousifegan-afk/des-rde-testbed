function R = rde_collect(out, P)
%RDE_COLLECT  Convert Simulink logs (To Workspace, structure with time) into the R struct.
%   R.meas  14 low-speed channels as received in the SMT telemetry stream (rde_signal_names('meas'))
%   R.imu   IMU words [ax ay az wx wy wz] (10 Hz, held), R.imu_new = refresh flag
%   R.veh   vehicle truth (rde_signal_names('veh'))
%   R.ctrl  PDU outputs = what the hardware did: [valve cmds(7) igniter A, B fired, sid, abort,
%           burn window, actuator power];  R.cpu  CPU requests;  R.avx  timer / PDU signals
%           [arm_perm trigger shotA shotB cont_ok estop ign_mode relay ignA_req ignB_req]
%   R.hr    fast stream (PCM/RATS): p_cf,rde [Pa] and a_c,rde [G] at 102.4 kHz for the whole run,
%           record flag of the paper's 0.5 s window, sample times
g = @(v) out.get(v);
yl = g('y_log'); ml = g('meas_log'); cl = g('ctrl_log'); bl = g('comb_log');
R.t    = yl.time(:);
R.y    = squeeze2(yl.signals.values);
smt    = squeeze2(ml.signals.values);
R.ctrl = squeeze2(cl.signals.values);
R.comb = squeeze2(bl.signals.values);
n = min([numel(R.t), size(R.y,1), size(smt,1), size(R.ctrl,1), size(R.comb,1)]);
R.t = R.t(1:n); R.y = R.y(1:n,:); smt = smt(1:n,:); R.ctrl = R.ctrl(1:n,:); R.comb = R.comb(1:n,:);
R.meas = smt(:,1:14); R.imu = smt(:,15:20); R.smt_frame = smt(:,21); R.imu_new = smt(:,22);
R.avx = local_opt(out, 'avx_log', n, 10);     % rocket timer / PDU signals
R.cpu = local_opt(out, 'cpu_log', n, 13);     % CPU outputs before the PDU (requests)
try
    vl = g('veh_log'); R.veh = squeeze2(vl.signals.values); R.veh = R.veh(1:n,:);
catch
    R.veh = zeros(n, 13);
end
try
    pl = g('pcm_log'); pcm = squeeze2(pl.signals.values); pcm = pcm(1:n,:);
    R.hr = rde_unframe(R.t, pcm, P);
catch
    R.hr = struct('t', [], 'p_cf', [], 'a_c', [], 'rec', [], 'fs', P.fs_high);
end
end

function A = local_opt(out, name, n, m)
try
    l = out.get(name); A = squeeze2(l.signals.values); A = A(1:n,:);
catch
    A = zeros(n, m);
end
end

function A = squeeze2(A)
% To Workspace may return N x m or m x 1 x N depending on signal dimensions
if ndims(A) == 3
    A = permute(A, [3 1 2]);
    A = reshape(A, size(A,1), []);
end
end
