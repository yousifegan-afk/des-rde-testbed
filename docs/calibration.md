# Calibration record

All fits use the digitised Fig. 9b ground-test traces (Goto et al. 2023) unless stated.
Digitising: raster figure, axes calibrated from tick marks, colour-tracked curves, 5-point
median; expect 1-2 % of full scale. Wall temperatures were read by hand (stair-stepped trace).

| Parameter | Value | Fitted to | Result |
|---|---|---|---|
| Line loss k (O2 / CH4) | 1.62e10 / 2.98e10 Pa·(kg/m³)/(kg/s)² | tank-line pressure p_t drop at flow start and recovery at close | p_t within 0.1-0.2 MPa through the burn |
| Tank wall heat transfer hA (O2 / CH4) | 184 / 53 W/K | tank pressure and temperature histories | pressures match; model gas temperature runs ~5 K below the line thermocouple |
| Injector Cd (fuel / ox) | 0.779 / 0.871 | cold-flow plenum pressures (-0.9..-0.1 s) | ±0.02 MPa |
| Backflow blockage s (fuel / ox) | 0.458 / 0.482 | burning plenum pressures | ±0.007 MPa; effective area 0.78 at pc/p_ple,ini = 0.70, matching Goto 2021 Fig. 9 regression (1 - 0.31·0.70 = 0.78) |
| c* efficiency | 0.93 | chamber pressure (z = 5 mm tap) | pc ±0.01 MPa over the burn |
| Throat tap ratio p_th/p_c | 0.63 | p_th,rde | ±0.008 MPa |
| Wall: Kh chamber / throat, TC lag, C/C k | 48 / 27.5, 1.77 s, 15 W/mK | flight wall TC (Fig. 9a, smooth trace) | RMS 63 K; heat flux ~2.6 MW/m² at 3 s agrees with Goto 2019 bulk correlation (0.023·G) |
| Motor valve command times | 0.41 / 0.83 s after FIRE | plenum pressure crossing 0.2 MPa (-1.54 / -1.12 s) | ±0.01 s |
| Wave-switch mass flux | 101.9 kg/m²s | switch "about 3 s" after ignition (Fig. 10) | |

## Independent checks (not used in fitting)

| Check | Model | Reference |
|---|---|---|
| O2 / CH4 used, ground | 1118 / 303 g | 1120 ± 223 / 306 ± 59 g (Table 1) |
| Property tables vs Table 1 mass balance | 1126 / 308 g | 1120 / 306 g (REFPROP in paper) |
| Goto 2021 test 1 (223 g/s, 5 kPa back pressure) | pc 0.307 MPa, Isp 257 s | 0.29 MPa, 257 ± 18 s |
| Goto 2021 tests 1-4, plenum pressures | within 0.02-0.06 MPa | Table 2 |
| Flight thrust / Isp | ~476 N / 276 s | 518 N / 290 ± 18 s |
| Detonation frequency, 3 waves | 19.96 kHz | 20.0 kHz |

## Known gaps

* Flight chamber pressure is ~6 % low with the ground-fitted c* efficiency.
* Lower-flow Goto 2021 points (tests 2-4) come out 10-20 % high in pc and Isp.
* The line-thermocouple temperatures are warmer than the modelled bulk gas temperature.

## Phase 1 (2026-09-27): mass flow by the paper's method

The validation now works out mass flow from the simulated DAQ channels with Goto 2023 Eqs. 1-2
(`scripts/rde_paper_massflow.m`), as the paper did, instead of reading the plant's true flow.

* Table 1 Cm is the value the paper *recovered* from its data, over t_ope, which includes the
  valve strokes. Applying the same procedure to the simulated data recovered 0.901 / 0.808
  (CH4 / O2) when the plant used 0.92 / 0.82. The plant now uses Table 1 Cm x Cm_corr
  (1.021 CH4, 1.016 O2), so the procedure returns 0.920 / 0.821 (ground) and 0.860 / 0.751
  (flight), matching Table 1.
* Injector Cd scaled with the flow (0.779 -> 0.795 fuel, 0.871 -> 0.885 O2) to keep the plenum
  pressures on Fig. 9b.
* c* efficiency kept at 0.93. Fitting it to the ground data alone after the Cm change gives 0.915
  (pc RMS 0.0106 instead of 0.0132 MPa) but drops flight Isp to 272 s (paper 290 +/- 18 s). The
  flight data imply ~4 % higher c* than ground; one value cannot fit both. Open item.
* t_ope: commanded valve-open time is 7.59 s O2, 7.17 s CH4; Table 1 gives 7.67 s and 7.32 s.
  The 0.35 s difference between the two in Table 1 (vs 0.42 s between the flow starts in Fig. 9b)
  suggests the fuel valves close ~0.07 s after the O2 valves, or that t_ope was taken from
  pressure data rather than commands. Left as a visible validation failure.
* Paper method also shows a start-up spike (Eq. 2 assumes a fully open valve while the valve is
  still stroking and the line pressure has not yet dropped). The digitised paper trace does not
  show it clearly; check against the original figure.

Ground after phase 1: 22 of 23 checks (t_ope CH4 fails). Flight: 12 of 12. Mean flow by the
paper's method 176.7 g/s ground (paper 175 +/- 11), 172.2 g/s flight (paper 182 +/- 11).

## Phase 2 (2026-10-12): engine split into component blocks

* Refactor first: rde_engine.m now composes rde_engine_areas, rde_chamber, rde_nozzle,
  rde_plenum (x3), rde_heat_flux, rde_wall_station (x2). Reference simulation and Simulink both
  matched phase 1 to 1e-10 (relative) before any physics change
  (_archive/baseline_phase1_ground_flight.mat).
* Fuel plenums f1 and f2 are now separate. Each gets half the fuel flow through half the fuel
  holes [assumed equal split]. Fig. 9b shows f1 about 2 % below f2 during the burn, so each has
  its own Cd, fitted on the burn window: f1 0.820 (RMS 4.9 kPa), f2 0.795 (RMS 5.0 kPa).
  The 2 % gap is close to the digitising accuracy (1-2 % of full scale), so treat it as weak.
* Goto 2019 (C2H4/O2, several throat geometries) found the averaged wall heat flux roughly
  proportional to channel mass flux. The model uses (mdot/A)^0.8 (Dittus-Boelter form). Over
  this test the flux range is small, so the two fit equally; open item if extrapolating.
* Since the phase 1 Cm correction (+2 % flow), the 3 -> 2 wave switch moved from 3.46 s to
  3.62 s after ignition ("about 3 s" in the text, tolerance 0.7 s). G_switch not refitted.

Ground after phase 2: 23 of 24 checks (t_ope CH4 still fails).

## Phase 3 (2026-10-13): sensor chains, fast field, IMU, inverse heat flux

Every check below compares the paper's number with the same number worked out from the
simulated records by the paper's own processing. Fitted values are labelled [fit] in
params/rde_params_daq.m.

| Parameter | Value | Fitted to | Result |
|---|---|---|---|
| Ground temperature logging path: hold / lag / phase | 0.5 s / 0.25 s / 0.05 s | stairs read from Fig. 9b (both wall TCs; least squares over 0-9 s) | rms 41 / 89 K (was 108 K with no logging path) |
| Low-frequency combustion unsteadiness (common 2 % of p_c + per tap) | see params | ripple on the 819.2 Hz p_c trace, Fig. 9b band ~30 kPa p-p | 5.5 kPa rms |
| Detonation wave shape: decay 0.08, secondary peak 0.40 | | ratio of the 40 and 20 kHz peaks, Fig. 12a | 40 kHz ~1.1 x 20 kHz |
| First-harmonic amplitude at p_cf | 5 kPa at 0.26 MPa | 20 kHz peak of Fig. 12a | 4.2-4.3 kPa |
| Velocity wander | 0.05 % rms, 20 ms | sharp 20 kHz line in the 0.32 s spectra | line within one 3 Hz bin |
| Broadband / 15-18 kHz hump at the fast gauge | 10 / 8 kPa rms | floor and hump of Fig. 12a-b | floor ~0.3 kPa, hump ~1 kPa |
| p_cf AC coupling + thermal shock | 1 s; 1.55 x rise via two 1.25 s lags | record mean +75 -> -20 kPa, Fig. 11a | +66 -> -12 kPa |
| Wall vibration per dp/dt | 6e-8 G/(Pa/s) | close-up +/-400 G, Fig. 11b | |
| Exhaust swirl | 1.55 % of r_c F, spin-up direction | spin-up 5.7 deg/s | 5.84 deg/s, 0.26 N m |

### Findings
* The 1/4-inch tube on each low-speed pressure tap (assumed ~350 Hz, zeta 0.15) attenuates
  the 20 kHz detonation content by more than 60 dB. The ripple on the Fig. 9 traces is therefore
  low-frequency combustion unsteadiness seen through the tube, not aliased detonation content.
* The ground heat-flux trace of Fig. 9b is a sawtooth. Running the Goto 2019 inverse (200 ms
  least-squares windows) on the stair-stepped ground TC record reproduces it: each TC step demands
  a flux spike that decays while the value is held. The digitised ground mean (2.4 MW/m2) is
  biased low by the 5-point median of the digitising, so the check uses the tops of the teeth.
* The flight heat flux from the same inverse method on the simulated TC agrees with Fig. 9a
  (rms 0.52 / 0.68 MW/m2) with no refit. A refit with the published C/C conductivity (35 W/m/K)
  reaches the same quality (needs tau_TC 2.5 s, exponent 0.66), so the published heat flux does
  not pin the wall model down further; the Phase 2 values were kept. Known gap: with the TC lag
  the inverse flux cannot drop at shutdown as sharply as the paper's does.
* Flight thrust from the IMU (Eq. 6, M dAy) and from p_c (Eqs. 7-8) agree within 0.1 % (482 N;
  paper 518 N). Isp from IMU thrust and Eq. 2 flow 287 s (paper 290 +/- 18). Velocity change
  8.09 m/s including the cold-flow thrust before ignition (paper 8.0). The cold-flow Isp before
  ignition matches the ideal Eq. 9-10 value (ratio 0.99), as the paper states.
* Spin-up: if the swirl torque follows the detonation direction (Sawada 2021) the model's
  3 -> 2 wave switch at ~3 s cancels most of it; 5.7 deg/s would then need ~8 % swirl, against the
  paper's 1.4 % bound. A constant spin-up-direction swirl of 1.55 % fits; the option is kept
  (P.veh.torque_follows_wave).
* Goto 2023 quotes O.A. 4.8 Grms for a_c,rde, but Figs. 11-12 show +/-400 G peaks and PSD lines
  of 10-300 G^2/Hz, two orders of magnitude more. The model follows the figures.

## Phase 4: avionics top level (Kawasaki 2022 Fig. 4)

Nothing was fitted in Phase 4. The timer times (arming permission, trigger, igniter pair A at
ignition, pair B 1.0 s later) are taken from Goto 2023 and Kawasaki 2022. The PDU logic is
written from the papers' description; the continuity check and the ground E-stop are additions
for a ground stand ([asm]).

| Scenario | Outcome | Check |
|---|---|---|
| ground (timer fires the igniters, paper) | nominal, burn 6.06 s, 29/30 | same as Phase 3: the restructure moved no result |
| ground_mcu (MCU requests the shots via the PDU) | nominal, burn 6.06 s, 29/30 | identical engine behaviour to the timer path |
| fault_estop (E-stop 2 s into the burn) | abort 9, burn 2.07 s | relay drops, pneumatic run valves close, flame out 0.1 s later |
| fault_ignopen (pair A open, timer path) | nominal run, ignition at +1.00 s | pair B lights the engine; burn 5.06 s |
| fault_ignopen_mcu (pair A open, MCU path) | abort 10 at FIRE, no propellant used | continuity check stops the run before any valve opens |
| flight | 22/22 | IMU thrust 482 N, Isp 287 s, dv 8.09 m/s, spin-up 5.85 deg/s |

### Findings
* With power removed by the E-stop the motor-driven valves (F2a/b, O2a/b) stay where they are;
  only the spring-return pneumatic run valves close. The pneumatic valves are the real safing
  barrier, which is why the N2 actuation supply matters as much as the propellant side.
* On the paper's ignition path the MCU cannot inhibit the igniter shots: an open igniter A is
  only caught when pair B lights the engine 1 s later, after a further 1 s of unburnt propellant
  through the chamber. In MCU mode the same fault is caught at FIRE before any valve opens. That is the
  argument for MCU-commanded ignition on a ground stand.
* Generated C for the CPU (Stateflow sequencer and abort monitor): Embedded Coder ERT, generic
  ARM Cortex-M word sizes, compiled with the host MinGW gcc as a check (codegen/compile_check.txt).

## Phase 5: logging, console, property views, regression

* Live logs: SMT, PCM and status streams written as CSV (flushed every 0.25 s) and MAT (every
  1 s) during the run under runs/<run>/live/.
* Real-gas views (CoolProp): ideal-gas Eq. 1 would under-read the propellant used by 16 % (CH4,
  Z ~0.81) and 5 % (O2, Z ~0.94) on the ground test. The real-gas Eq. 1 on the recorded p, T
  recovers 301 / 1097 g against the plant's 305 / 1119 g: the remaining 1-2 % is the sensor and
  logging chain (Table 1 uncertainty is about 20 %).
* Regression baselines for ground and flight in tests/baseline: key numbers (abort, burn time,
  p_c, Eq. 2 flow and phi, Cm, peak TC, detonation peak, IMU thrust and Isp, validation count)
  with stated tolerances, so a behaviour change shows up as a named number.
* Fault settings are the tunable struct FLT, so fault scenarios reuse the compiled model. The
  Phase 4 fault runs (E-stop, igniter faults) took 70-100 s of wall time each, run back to back
  after a ground run.

### Cm correction refitted after Phase 3 (2026-10-13)
The per-sensor chains (line sensor lags, ground TC logging path) moved the Cm that the paper's
Eq. 1-2 procedure recovers from the simulated records to 0.933 / 0.806 (ground, CH4 / O2),
against Table 1's 0.92 / 0.82. Cm_corr refitted on ground data only: 1.021 / 1.016 -> 1.007 /
1.034. Result: ground 0.920 / 0.820, and flight, not used in the fit, 0.859 / 0.756 against
Table 1's 0.86 / 0.75 (was 0.871 / 0.743). Ground 29/30, flight 22/22 after the refit.
