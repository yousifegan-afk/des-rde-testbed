function P = rde_params(S)
%RDE_PARAMS  Parameter set for the DES-RDE testbed model.
%
%   P = rde_params(S) builds the parameter struct for scenario S (see rde_scenario).
%
%   Every value carries a source tag:
%     [G23]  Goto et al., J. Spacecraft Rockets 60(1), 2023 (S-520-31 RDE flight paper)
%     [K22]  Kawasaki et al., AIAA 2022-0229 (DES system design)
%     [G21]  Goto et al., Shock Waves 31, 2021 (effective injector area / backflow)
%     [G19]  Goto et al., J. Propulsion Power 35(1), 2019 (heat flux, C/C properties)
%     [fit]  calibrated to the digitised Fig. 9b ground traces (see docs/calibration.md)
%     [ds]   manufacturer datasheet
%     [asm]  engineering assumption, flagged in README
%   Property tables: CoolProp 8.0 (real-gas CH4/O2/N2) and Cantera 3.2 GRI-Mech 3.0
%   (CH4/O2 equilibrium), generated offline into data/rde_property_tables.mat.

if nargin < 1, S = rde_scenario('ground'); end
root = fileparts(fileparts(mfilename('fullpath')));

%% ---- sample rates ----------------------------------------------------------------
P.Ts_daq  = 1/819.2;          % [s] low-rate DAQ, also controller rate            [G23]
P.Ts_ctrl = P.Ts_daq;         % [s] sequencer / abort monitor rate                 [asm]
P.Ts_base = P.Ts_daq/2;       % [s] fixed solver step (ode3)                        [asm]
P.fs_high = 102400;           % [Hz] high-rate channel sample rate (0.32 s = 2^15)  [G23]

%% ---- engine geometry  [G23 Sec. II, Fig. 2] -------------------------------------
P.A_th   = 1166e-6;           % [m2] throat area
P.A_ch   = 1759e-6;           % [m2] detonation channel area
P.eps_e  = 6.1;               % [-]  nozzle expansion ratio
P.r_c    = 0.035;             % [m]  channel centre radius
P.A_inj_f = 2*72*pi/4*(0.8e-3)^2;   % [m2] fuel holes: 72 triplets x 2 x d0.8 mm (split f1/f2 plenums)
P.A_inj_o = 72*pi/4*(1.8e-3)^2;     % [m2] oxidiser holes: 72 x d1.8 mm

%% ---- feed system  [G23 Sec. II, Fig. 4; K22 Fig. 9] -----------------------------
P.V_f    = 9.64e-3;           % [m3] CH4 tank incl. piping (corrected volume)       [G23]
P.V_o    = 26.2e-3;           % [m3] O2 tanks OTa-c incl. piping                    [G23]
P.V_n    = 3.53e-3;           % [m3] N2 actuation tank                              [G23]
P.A_ori_f = pi/4*(1.9e-3)^2;  % [m2] RFO orifice                                     [G23]
P.A_ori_o = pi/4*(3.7e-3)^2;  % [m2] ROO orifice                                     [G23]
% Orifice correction factor. Table 1 gives Cm as the paper RECOVERED it (Eq. 1-2 applied to the
% measured p_t, T_t over t_ope, which includes the valve strokes). The plant value is set so that
% the same procedure applied to the simulated DAQ data returns the Table 1 value
% (scripts/rde_paper_massflow.m): plant Cm = Table 1 Cm x Cm_corr.                  [G23 Table 1 + fit]
% Refitted 2026-10-13 after the phase-3 sensor chains (was 1.021 / 1.016 with the generic sensor
% model): the TC logging path and line sensor lags move the recovered Cm by -1.4 % / +1.7 %.
P.Cm_corr_f = 1.007;  P.Cm_corr_o = 1.034;
P.Cm_f   = S.Cm_f * P.Cm_corr_f;
P.Cm_o   = S.Cm_o * P.Cm_corr_o;
P.gam_f  = 1.31;  P.gam_o = 1.40;       % ideal-gas gamma used in Eq. 2             [G23]
P.R_f    = 518.27; P.R_o = 259.83; P.R_n = 296.80;   % [J/kg/K] (CoolProp)
P.k_line_f = 2.98e10;         % [Pa.kg/m3/(kg/s)^2] tank-to-sensor line loss dp = k*mdot^2/rho [fit]
P.k_line_o = 1.62e10;         %                                                      [fit]
P.hA_f   = 53;                % [W/K] tank wall heat transfer                        [fit]
P.hA_o   = 184;               % [W/K]                                                 [fit]
P.T_amb  = S.T_amb;
P.pb     = S.pb;
P.OF_st  = 4.0;               % [-] stoichiometric O/F mass ratio for CH4/O2

%% ---- valves and actuation  [K22 Fig. 9] -----------------------------------------
% valve order: 1 F2a 2 F2b 3 O2a 4 O2b (motor)  5 RFa 6 RFb 7 ROa 8 ROb (pneumatic)
P.stroke = [0.25 0.25 0.25 0.25 0.10 0.10 0.10 0.10];  % [s] full stroke             [asm/fit]
P.tau_v  = 0.01;              % [s] position servo smoothing                           [asm]
P.p_reg  = 0.70e6;            % [Pa] NRG regulated actuation pressure                 [asm]
P.p_open_min = 0.40e6;        % [Pa] minimum pressure to hold pneumatic valves open   [asm]
P.A_vent = 1.0e-6;            % [m2] NRF vent effective area                          [asm]

%% ---- injector  [G21 Eq. 11-12] --------------------------------------------------
P.Cd_inj_f = 0.795;           % (single-plenum value, kept for reference)
P.Cd_inj_f1 = 0.820;          % [-] fuel plenum f1 holes (Fig. 9b p_ple,f1 RMS 4.9 kPa) [fit, phase 2]
P.Cd_inj_f2 = 0.795;          % [-] fuel plenum f2 holes (Fig. 9b p_ple,f2 RMS 5.0 kPa) [fit, phase 2]
P.split_f1 = 0.5;             % [-] share of the fuel flow through plenum f1 (equal hole sets)  [asm]
P.Cd_inj_o = 0.885;           % [-]                                                   [fit, refit phase 1]
P.s_blk_f  = 0.458;           % [-] backflow blockage: A_ef = A(1 - s*pc/pple)        [fit, agrees with G21 Fig. 9]
P.s_blk_o  = 0.482;           %                                                       [fit]

%% ---- chamber and nozzle -----------------------------------------------------------
P.eta_cstar = 0.93;           % [-] c* efficiency vs equilibrium (pc tap z=5 mm) [fit; ground alone would give 0.915 after the phase-1 Cm_corr, flight needs ~0.97: single value kept]
P.k_th      = 0.63;           % [-] throat tap pressure / chamber pressure              [fit]
P.sep_ratio = 0.37;           % [-] Summerfield separation p_sep/p_b (0.35-0.40)       [Stark 2005]
P.mf_min    = 0.005;          % [kg/s] minimum fuel flow for ignition / sustained burn  [asm]
P.mo_min    = 0.020;          % [kg/s]                                                   [asm]

%% ---- wall thermal model  [G23 Sec. III.B; G19 Table 3] -----------------------------
% 1-D radial conduction at z = 10 mm (chamber) and z = 66 mm (throat):
% C/C from r = 39 mm (channel outer wall) to 50.5 mm (OD 101 mm [G23]), copper to 65 mm [asm].
P.r_in = 0.039; P.r_cc = 0.0505; P.r_out = 0.065;
P.n_cc = 12; P.n_cu = 3;
P.k_cc  = 15;   P.rho_cc = 1650; P.c_cc = 720;   % C/C: k radial [fit, range 5-40], rho,c [G19]
P.k_cu  = 403;  P.rho_cu = 8930; P.c_cu = 385;   % copper C1100                        [G19]
P.Kh_c  = 48.0;               % h = Kh * (mdot/A)^0.8 [W/m2K], chamber                 [fit]
P.Kh_th = 27.5;               % throat (uses mdot/A_th)                                [fit]
P.eta_Taw = 0.90;             % adiabatic wall temperature / T_ad                      [asm]
P.tc_depth = 1e-3;            % [m] thermocouple recess from wall                      [G23]
P.tau_TC   = 1.77;            % [s] thermocouple response lag                          [fit]
P.wall = local_wall(P);

%% ---- detonation wave model  [G23 Sec. III.C, Fig. 10] -------------------------------
P.v_det3   = 1463;            % [m/s] 3-wave mode, +omega_y direction
P.v_det2   = 1614;            % [m/s] 2-wave mode, -omega_y direction
P.G_switch = 101.9;           % [kg/m2/s] channel mass flux at 3->2 wave switch (~3 s)   [fit to Fig. 10]
P.G_hyst   = 2.0;             % [kg/m2/s] hysteresis band                              [asm]

%% ---- sensor chains, fast pressure field, telemetry, IMU, vehicle (Phase 3) ---------------
% see params/rde_params_daq.m (called at the end, once the geometry and rates are set)

%% ---- abort limits (testbed additions; not published for the DES) --------------------
P.lim.pc_light     = 0.15e6;  % [Pa] chamber pressure proving ignition
P.lim.t_light      = 1.20;    % [s] after ignition A by which light must be proven
P.lim.pc_max       = 0.45e6;  % [Pa] overpressure (nominal peak 0.29 MPa)
P.lim.ple_ratio_min= 1.30;    % [-] min plenum/chamber ratio (nominal 1.9 ox, 2.1 fuel)
P.lim.Tw_max       = 1600;    % [K] wall TC limit (nominal peak ~1450 K, Fig. 9)
P.lim.p_act_min    = 0.40e6;  % [Pa] actuation supply
P.lim.t_arm_ratio  = 0.30;    % [s] backflow check armed this long after ignition A
P.lim.n_persist    = 8;       % samples a limit must be exceeded before tripping (~10 ms)

%% ---- property tables ---------------------------------------------------------------
T = load(fullfile(root,'data','rde_property_tables.mat'));
pr = T.props;
P.tab.rho = pr.rho_kgm3(:)';  P.tab.T = pr.T_K(:)';
gasnames = {'CH4','O2','N2'};
for i = 1:3
    g = pr.(gasnames{i});
    P.tab.(gasnames{i}).p    = g.p_Pa;
    P.tab.(gasnames{i}).cv   = g.cv_JkgK;
    P.tab.(gasnames{i}).dudr = g.dudrho_T;
end
P.tab.phi   = pr.comb.phi(:)';  P.tab.pc = pr.comb.pc_Pa(:)';
P.tab.Tad   = pr.comb.Tad_K;    P.tab.gam = pr.comb.gamma_frozen;
P.tab.cstar = pr.comb.cstar_ideal_ms;

%% ---- state vector and initial conditions ---------------------------------------------
P.idx = rde_index(P);
P.nx  = P.idx.nx;
x0 = zeros(P.nx,1);
x0(P.idx.m_f) = rde_rho_pT(P.tab, 'CH4', S.p_f0, S.T_f0) * P.V_f;
x0(P.idx.T_f) = S.T_f0;
x0(P.idx.m_o) = rde_rho_pT(P.tab, 'O2', S.p_o0, S.T_o0) * P.V_o;
x0(P.idx.T_o) = S.T_o0;
x0(P.idx.m_n) = rde_rho_pT(P.tab, 'N2', S.p_n0, S.T_amb) * P.V_n;
x0(P.idx.Twc) = S.T_amb;
x0(P.idx.Twt) = S.T_amb;
x0(P.idx.TCc) = S.T_amb;
x0(P.idx.TCt) = S.T_amb;
P.x0 = x0;

%% ---- faults --------------------------------------------------------------------------
P.fault = S.fault;

%% ---- DAQ / telemetry / IMU / vehicle --------------------------------------------------
P = rde_params_daq(P, S);
end

% ------------------------------------------------------------------------------------------
function W = local_wall(P)
n  = P.n_cc + P.n_cu;
ecc = P.r_in + (P.r_cc-P.r_in)*(0:P.n_cc)/P.n_cc;
ecu = P.r_cc + (P.r_out-P.r_cc)*(1:P.n_cu)/P.n_cu;
W.edges = [ecc ecu];                          % n+1 node boundaries
W.r     = 0.5*(W.edges(1:end-1)+W.edges(2:end));
W.k     = [P.k_cc*ones(1,P.n_cc)  P.k_cu*ones(1,P.n_cu)];
W.rc    = [P.rho_cc*P.c_cc*ones(1,P.n_cc)  P.rho_cu*P.c_cu*ones(1,P.n_cu)];
W.vol   = 0.5*(W.edges(2:end).^2 - W.edges(1:end-1).^2);   % per radian per metre
W.n     = n;
W.r_tc  = P.r_in + P.tc_depth;
end
