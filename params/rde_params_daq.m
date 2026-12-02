function P = rde_params_daq(P, S)
%RDE_PARAMS_DAQ  Sensor chains, fast pressure field, telemetry, IMU and vehicle (Phase 3).
%   Called by rde_params. Source tags as in rde_params:
%     [G23] Goto 2023 JSR   [K22] Kawasaki 2022 AIAA 2022-0229   [G19] Goto 2019 JPP
%     [ds] datasheet   [fit] calibrated   [asm] assumption (not published for the DES)
%
%   Each low-rate channel passes through the same chain of stages, as on the vehicle:
%     port (pressure tap + tube, or thermocouple bead)  ->  transducer (lag, static error, faults)
%     ->  anti-alias filter  ->  sample/hold at 819.2 Hz + ADC  ->  telemetry frame (SMT)
%   The analogue stages run at 102.4 kHz inside each 819.2 Hz frame (125 sub-samples), so
%   anything above the 409.6 Hz Nyquist limit that survives the tube and filter aliases.

%% ---- rates -------------------------------------------------------------------------
P.daq.nf  = round(P.fs_high * P.Ts_daq);     % 125 analogue sub-samples per 819.2 Hz frame
P.daq.os  = 4;                                % fast channels generated at 4 x 102.4 kHz
P.daq.no  = P.daq.nf * P.daq.os;              % 500 oversampled points per frame
P.daq.dtf = P.Ts_daq / P.daq.nf;              % 9.77 us
P.daq.dto = P.Ts_daq / P.daq.no;              % 2.44 us

%% ---- low-rate channel table (order = rde_signal_names('meas')) ---------------------
%  kind 1 pressure tap + tube (2nd-order), 2 gas thermocouple bead (1st-order), 3 wall TC
%  (bead lag is part of the plant wall model), src = index into y (0 = ambient temperature),
%  tap = column of the fast tap-pressure frame (0 = none).
%           name       src kind  fn[Hz] zeta  tau[s] tap   tr_tau  FS      err      noise   aa_fc  lo
C = {      'pt_f',      3,  1,    60,   0.7,  0,     0,    2e-4,   20e6,   0.2e6,   5e3,    300,   0
           'pt_o',      4,  1,    60,   0.7,  0,     0,    2e-4,   20e6,   0.2e6,   5e3,    300,   0
           'Tt_f',      5,  2,    0,    0,    0.5,   0,    0,      1300,   2,       0.2,    10,    0
           'Tt_o',      6,  2,    0,    0,    0.5,   0,    0,      1300,   2,       0.2,    10,    0
           'pple_f1',  11,  1,    350,  0.15, 0,     3,    2e-4,   2e6,    0.01e6,  1.5e3,  300,   0
           'pple_f2',  12,  1,    350,  0.15, 0,     4,    2e-4,   2e6,    0.01e6,  1.5e3,  300,   0
           'pple_o',   13,  1,    350,  0.15, 0,     5,    2e-4,   2e6,    0.01e6,  1.5e3,  300,   0
           'pc',       14,  1,    350,  0.15, 0,     1,    2e-4,   1e6,    0.005e6, 1.0e3,  300,   0
           'pth',      15,  1,    350,  0.15, 0,     2,    2e-4,   1e6,    0.005e6, 0.6e3,  300,   0
           'Tc',       23,  3,    0,    0,    0,     0,    0,      1700,   5,       1,      10,    0
           'Tth',      24,  3,    0,    0,    0,     0,    0,      1700,   5,       1,      10,    0
           'p_act',    25,  1,    60,   0.7,  0,     0,    2e-4,   2e6,    0.02e6,  2e3,    300,   0
           'pt_n',     40,  1,    60,   0.7,  0,     0,    2e-4,   20e6,   0.2e6,   5e3,    300,   0
           'Tt_n',      0,  2,    0,    0,    0.5,   0,    0,      1300,   2,       0.2,    10,    0};
% Sources:  tube natural frequency / damping: 1/4-inch tube through a 2 mm hole [G23 Sec. II],
%   length not published -> 350 Hz, zeta 0.15 (about 0.25 m of tube) [asm]; tank-line taps 60 Hz [asm].
%   Keller PAA-21Y piezoresistive response 0.2 ms [ds]; static error 0.2 MPa / 2 K for the tank
%   sensors as quoted in the paper [G23 Sec. II]; others [ds/asm]. Anti-alias filter: DES
%   conditioning electronics not published -> 2nd-order Butterworth 300 Hz (pressure), 10 Hz (TC) [asm].
nc = size(C,1);
P.ch.n     = nc;
P.ch.name  = C(:,1)';
P.ch.src   = cell2mat(C(:,2))';
P.ch.kind  = cell2mat(C(:,3))';
P.ch.fn    = cell2mat(C(:,4))';
P.ch.zeta  = cell2mat(C(:,5))';
P.ch.tau   = cell2mat(C(:,6))';
P.ch.tap   = cell2mat(C(:,7))';
P.ch.tr_tau= cell2mat(C(:,8))';
P.ch.FS    = cell2mat(C(:,9))';
P.ch.err   = cell2mat(C(:,10))';
P.ch.noise = cell2mat(C(:,11))';
P.ch.aa_fc = cell2mat(C(:,12))';
P.ch.lo    = cell2mat(C(:,13))';
P.ch.bits  = 16*ones(1,nc);                       % ADC resolution [asm]
P.ch.realistic = S.sensors_realistic;
P.ch.seed  = S.seed;
% discrete filters at 102.4 kHz, one biquad per channel per stage (rows = channels)
dt = P.daq.dtf;
P.ch.port_b = zeros(nc,3); P.ch.port_a = zeros(nc,3);
P.ch.tr_b   = zeros(nc,3); P.ch.tr_a   = zeros(nc,3);
P.ch.aa_b   = zeros(nc,3); P.ch.aa_a   = zeros(nc,3);
for k = 1:nc
    switch P.ch.kind(k)
        case 1, [b, a] = local_zoh2(P.ch.fn(k), P.ch.zeta(k), dt);
        case 2, [b, a] = local_lag1(P.ch.tau(k), dt);
        otherwise, b = [1 0 0]; a = [1 0 0];
    end
    P.ch.port_b(k,:) = b; P.ch.port_a(k,:) = a;
    [b, a] = local_lag1(P.ch.tr_tau(k), dt);  P.ch.tr_b(k,:) = b; P.ch.tr_a(k,:) = a;
    [b, a] = local_butter2(P.ch.aa_fc(k), 1/dt); P.ch.aa_b(k,:) = b; P.ch.aa_a(k,:) = a;
end

%% ---- fast pressure field (in-model, whole burn)  [G23 Secs. II, III.C; Figs. 11-12] ----
% Each detonation wave is a sharp pressure rise with an exponential expansion behind it and a
% weaker secondary peak half a spacing later (the 40 kHz component of Fig. 12). The waves travel
% at v_det (rde_combustion_step), with small velocity, spacing and amplitude jitter. The pressure
% seen at each tap is the sum over the waves at that tap's azimuth.
P.ff.A1_ref   = 5.0e3;        % [Pa] first-harmonic amplitude at p_cf (z = 10 mm) at pc_ref   [fit, Fig. 12]
P.ff.pc_ref   = 0.26e6;       % [Pa] (flight mean chamber pressure)                         [G23]
P.ff.tau      = 0.08;         % expansion decay, fraction of the wave spacing                  [fit, Fig. 11b]
P.ff.beta     = 0.40;         % secondary peak, fraction of the main peak (40 kHz ~1.25 x 20 kHz) [fit, Fig. 12a]
P.ff.rise     = 0.05;         % rise, fraction of the wave spacing (2.5 us at 20 kHz)           [asm]
P.ff.sig_v    = 0.0005;       % rms velocity wander (fraction); keeps the 20 kHz line sharp     [fit, Fig. 12a]
P.ff.tau_v    = 20e-3;        % [s] velocity wander correlation time                            [asm]
P.ff.sig_s    = 0.03;         % [rad] rms wave-spacing jitter                                   [asm]
P.ff.tau_s    = 3.0e-3;       % [s]                                                             [asm]
P.ff.sig_a    = 0.15;         % rms wave-to-wave amplitude jitter (fraction)                    [asm]
P.ff.tau_a    = 1.0e-3;       % [s]                                                             [asm]
% taps: 1 pc (z = 5 mm), 2 pth (z = 66 mm), 3 plenum f1, 4 plenum f2, 5 plenum O2; pcf at z = 10 mm
P.ff.tap_alpha = [pi/2 pi 0 pi/2 pi];        % [rad] azimuth (not published)                [asm]
P.ff.tap_gain  = [1.0 0.3 0.05 0.05 0.08];   % detonation amplitude relative to p_cf         [asm]
P.ff.pcf_alpha = 0;
% low-frequency combustion unsteadiness (sets the ripple on the 819.2 Hz traces of Fig. 9)
P.ff.f_lf     = 250;          % [Hz] corner of the band-limited unsteadiness                    [asm]
P.ff.lf_c     = 0.020;        % common chamber component, rms fraction of pc                    [fit, Fig. 9b ripple]
P.ff.lf_gain  = [1.0 0.63 0.5 0.5 0.6];      % share of the common component at each tap    [asm, pth = k_th]
P.ff.lf_ind   = [0.004 0.002 0.010 0.010 0.014];  % independent part, fraction of pc         [fit, Fig. 9b ripple]
% irregular (non-periodic) pressure fluctuation at the fast gauge: broadband floor and the
% 15-18 kHz hump seen in Fig. 12a-b (not discussed in the paper). Only the fast gauge sees it
% (the low-speed taps' tubes remove it; it does not load the structure, so a_c does not see it).
P.ff.bb_rms   = 10e3;         % [Pa] broadband rms (white to 51.2 kHz) at pc_ref                [fit, Fig. 12a floor]
P.ff.hump_f0  = 16.5e3;       % [Hz]                                                            [fit, Fig. 12a-b]
P.ff.hump_bw  = 2.5e3;        % [Hz]                                                            [fit]
P.ff.hump_rms = 8e3;          % [Pa]                                                            [fit]
P.ff.seed     = S.seed;
[P.ff.smean, P.ff.snorm] = local_shape_norm(P.ff);

%% ---- fast channels: p_cf,rde (PCB 113B26) and a_c,rde (PCB M353B18)  [G23; ds] -------
P.fast.dtc      = 1.0;        % [s] AC-coupling discharge time constant of the pcf chain        [ds, consistent with Fig. 11a offset]
% thermal-shock error of the piezoelectric gauge: while burning the output drifts negative as the
% diaphragm heats (two first-order lags, driven by the pressure rise since ignition). With the
% AC coupling it reproduces the mean of Fig. 11a falling from about +75 to -20 kPa across the
% record (the decay is faster than the coupling alone allows).
P.fast.th_K     = 1.55;       % [-] final error per unit pressure rise                          [fit, Fig. 11a]
P.fast.th_tau   = 1.25;       % [s] each lag                                                    [fit, Fig. 11a]
P.fast.aa_fc    = 50e3;       % [Hz] 4th-order Butterworth before decimation to 102.4 kHz (passes the 40 kHz peak) [asm]
P.fast.FS_p     = 1.0e6;      % [Pa] +/- range of the pcf channel                               [asm]
P.fast.noise_p  = 200;        % [Pa] rms electrical noise                                       [asm]
P.fast.K_acc    = 6.0e-8;     % [G per Pa/s] wall radial acceleration per dp/dt at the wall    [fit, Fig. 11b +/-400 G]
P.fast.acc_fr   = 70e3;       % [Hz] accelerometer mounted resonance                            [ds, >= 70 kHz]
P.fast.acc_Q    = 30;         % [-]                                                             [asm]
P.fast.FS_a     = 500;        % [G] +/- measurement range                                       [ds]
P.fast.noise_a  = 0.05;       % [G] rms                                                         [ds]
P.fast.bits     = 16;         %                                                                 [asm]
fso = P.fs_high * P.daq.os;
[b1, a1, b2, a2] = local_butter4(P.fast.aa_fc, fso);
P.fast.aa_b = [b1; b2]; P.fast.aa_a = [a1; a2];
[P.fast.acc_b, P.fast.acc_a] = local_reson(P.fast.acc_fr, P.fast.acc_Q, fso);
P.fast.hp_a = P.fast.dtc / (P.fast.dtc + P.daq.dto);

%% ---- telemetry  [G23 Sec. II, Fig. 4] ----------------------------------------------------
% SMT: low-speed pressures, thermocouples (819.2 Hz) and IMU (10 Hz).  PCM / RATS: p_cf, a_c at
% 102.4 kHz for 0.5 s starting 0.7 s after ignition (the in-model field runs the whole burn; the
% whole-burn record is kept as an engineering stream beyond what the paper had).
P.tm.rec_t0    = 0.7;         % [s] after ignition                                              [G23]
P.tm.rec_len   = 0.5;         % [s]                                                             [G23]
% Ground test only: every temperature trace in Fig. 9b (wall TCs and tank-line T_t) is stair-
% stepped, while the flight traces are smooth. Modelled as a slow ground logging path for the
% temperature channels: values held for tc_hold and lagged by tc_delay.                        [fit, Fig. 9b]
P.tm.tc_hold   = 0.5;         % [s] hold                       (least-squares fit to the read stairs:
P.tm.tc_delay  = 0.25;        % [s] lag                         rms 70 K over 0-9 s, both TCs)
P.tm.tc_phase  = 0.05;        % [s] first update (logger clock, free-running)
P.tm.tc_ch     = [3 4 10 11 14];   % temperature channels on that path (tank-line T_t stairs too, Fig. 9b)
P.tm.ground_tc = double(S.pb > 1e3);
P.tm.nbuf      = 2048;        % delay buffer length (samples), > tc_delay/Ts_daq

%% ---- IMU (Xsens MTi-630) and vehicle  [G23 Sec. III.D; ds] --------------------------------
P.imu.r     = [-74.1e-3; -543e-3; -98.64e-3];   % [m] position from the CG (xs, ys, zs)          [G23]
P.imu.n_avg = round(0.1 / P.Ts_daq);            % 10 Hz output                                    [G23]
P.imu.acc_nd = 60e-6 * 9.80665;                 % [m/s^2/sqrt(Hz)] noise density                 [ds]
P.imu.gyr_nd = 0.007 * pi/180;                  % [rad/s/sqrt(Hz)]                               [ds]
P.imu.acc_bias = [0.02; -0.015; 0.01];          % [m/s^2] in-run bias (removed by the paper's pre-run subtraction) [asm]
P.imu.gyr_bias = [0.1; 0.05; -0.08] * pi/180;   % [rad/s]                                        [asm]
P.veh.flight = double(S.pb < 1e3);
P.veh.M0     = 389.5;          % [kg] total system mass                                          [G23]
P.veh.Iy     = 15.5;           % [kg m^2] axial moment of inertia                                 [G23]
P.veh.w0     = [0; 30; 0] * pi/180;   % [rad/s] initial spin (not published)                     [asm]
P.veh.nut    = 0.5 * pi/180;   % [rad/s] coning amplitude about x/z                               [asm]
% Roll torque from exhaust swirl, torque = swirl * r_c * F, in the spin-up direction while burning.
% swirl = 1.55 % reproduces the measured spin-up (5.7 deg/s, mean 0.26 N m); the paper bounds the
% swirl loss at 1.4 %.                                                                          [fit, G23]
% Option: torque_follows_wave = 1 makes it follow the detonation direction (Sawada 2021); with the
% model's 3 -> 2 wave switch the spin-up then almost cancels (needs ~8 % swirl to reach 5.7 deg/s).
P.veh.swirl  = 0.0155;
P.veh.torque_follows_wave = 0;

%% ---- avionics: rocket timer / pyro supply (Phase 4)  [K22 Fig. 4; G23 Sec. II] -----------------
% The rocket timer fires igniter pair A t_ignA after the trigger and pair B dt_ignB later (1.0 s,
% G23). Same timeline as the MCU sequencer chart, so both ignition paths fire at the same time.
P.av.t_ignA  = S.seq.t_ignA - S.seq.t_pneu;
P.av.dt_ignB = S.seq.dt_ignB;
P.av.t_pulse = S.seq.t_pulse;
end

% ==========================================================================================
function [b, a] = local_zoh2(fn, zeta, dt)
% ZOH discretisation of wn^2/(s^2 + 2 zeta wn s + wn^2) as a biquad (direct form)
wn = 2*pi*fn;
A = [0 1; -wn^2 -2*zeta*wn]; B = [0; wn^2];
M = expm([A B; zeros(1,3)] * dt);
Ad = M(1:2,1:2); Bd = M(1:2,3);
b = [0, Bd(1), -Ad(2,2)*Bd(1) + Ad(1,2)*Bd(2)];
a = [1, -(Ad(1,1)+Ad(2,2)), Ad(1,1)*Ad(2,2) - Ad(1,2)*Ad(2,1)];
end

function [b, a] = local_lag1(tau, dt)
if tau <= 0, b = [1 0 0]; a = [1 0 0]; return, end
p = exp(-dt/tau);
b = [1-p 0 0]; a = [1 -p 0];
end

function [b, a] = local_butter2(fc, fs)
% bilinear 2nd-order Butterworth low-pass with pre-warping
K = tan(pi*fc/fs); q = sqrt(2);
n = 1/(1 + q*K + K^2);
b = [K^2 2*K^2 K^2]*n;
a = [1 2*(K^2-1)*n (1 - q*K + K^2)*n];
end

function [b1, a1, b2, a2] = local_butter4(fc, fs)
K = tan(pi*fc/fs);
Q = [1/(2*cos(pi/8)) 1/(2*cos(3*pi/8))];
B = zeros(2,3); Aa = zeros(2,3);
for i = 1:2
    n = 1/(1 + K/Q(i) + K^2);
    B(i,:) = [K^2 2*K^2 K^2]*n;
    Aa(i,:) = [1 2*(K^2-1)*n (1 - K/Q(i) + K^2)*n];
end
b1 = B(1,:); a1 = Aa(1,:); b2 = B(2,:); a2 = Aa(2,:);
end

function [b, a] = local_reson(fr, Q, fs)
% 2nd-order resonant low-pass wr^2/(s^2 + wr/Q s + wr^2), bilinear with pre-warping (unity DC gain)
K = tan(pi*fr/fs);
n = 1/(1 + K/Q + K^2);
b = [K^2 2*K^2 K^2]*n;
a = [1 2*(K^2-1)*n (1 - K/Q + K^2)*n];
end

function [smean, snorm] = local_shape_norm(F)
% Mean and first-harmonic amplitude of the equally spaced wave train, for N = 1..4 waves,
% so that (sum - smean)/snorm has unit amplitude at the detonation frequency.
smean = zeros(1,4); snorm = ones(1,4);
th = linspace(0, 2*pi, 8193); th(end) = [];
for N = 1:4
    S = zeros(size(th));
    for k = 1:N
        d = mod(th - 2*pi*(k-1)/N, 2*pi);
        S = S + rde_wave_shape(d, N, F);
    end
    smean(N) = mean(S);
    snorm(N) = 2*abs(mean((S - smean(N)) .* exp(-1i*N*th)));
end
end
