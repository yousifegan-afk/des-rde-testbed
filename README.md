# DES-RDE testbed (Simulink / Stateflow)

Self-directed project by Yousif Egan, Sep to Oct 2026. Independent reconstruction from published papers; not affiliated with or endorsed by JAXA or ISAS.

![Ground firing test, simulated records against Goto et al. 2023 Fig. 9b](figures/ground/fig9_overview.png)

**Validation:** 29 of 30 ground checks and 22 of 22 flight checks within tolerance of the published data (`figures/ground/validation.txt`). Flight thrust from the simulated IMU record: 483 N, Isp 286 s.

**Requirements:** MATLAB R2026a with Simulink, Stateflow and Embedded Coder (code generation only). Python with CoolProp and Cantera is needed only to rebuild the property tables (`data/` ships a prebuilt set). The reference papers are not included; see Sources at the end.

A software testbed of the rotating detonation engine system flown on JAXA sounding rocket
S-520-31: the gaseous CH4/O2 blowdown feed system, the rocket timer and DES avionics (MCU and
PDU), the redundant valve and igniter sequence, the RDE combustor and nozzle, the wall thermal
response, the sensor chains, telemetry and the payload's motion. It is built for the **ground
firing test** and checked against the published ground and flight data. The rule throughout:
**model what the paper measured, the way they measured it** - every paper figure is reproduced
by passing the simulated records through the authors' own processing.

## Quick start

**Simplest:** open `model/RDE_Testbed.slx` and press **Run**. The model carries its own data
(model workspace) and adds its folders to the path when it loads. The saved model is the ground
test; results appear as `out`, and the SMT / PCM streams are written live to `runs/live/`.
Below the diagram, the operator panel (ARM, FIRE, ABORT, MANUAL, E-STOP, ignition authority)
acts on the running model, and the quick-look scopes draw the recorded tank, plenum and chamber
pressures, wall temperatures and sequencer state live. The same signals go to the Simulation
Data Inspector for scrolling back through a run.

**Operator console:** `rde_console` opens the GSE panel and telemetry quick look (arm key, FIRE,
ABORT, E-STOP, ignition-authority switch, live traces, status lamps). Pick a scenario, START RUN.
Scripted mode follows the scenario timeline; Manual mode waits for the operator.

Scripted runs (logs, plots and validation saved under `runs/`):

```matlab
cd <this folder>
rde_setup                    % add paths
R = rde_run('ground');       % nominal ground test
R = rde_run('flight');       % flight: thrust from the IMU, Isp, spin-up
rde_run_all                  % every scenario incl. fault and avionics cases, one line each
results = runtests('RDETestbedTests'); table(results)
rde_codegen_controller       % Embedded Coder C for the MCU CPU (ARM Cortex-M) + host compile check
build_rde_testbed            % regenerate model/RDE_Testbed.slx from code
rde_make_property_tables     % rebuild data/ tables with CoolProp + Cantera on this machine
```

`rde_run` never changes the saved model: other scenarios are passed as
`Simulink.SimulationInput` variables. Fault settings are a tunable parameter (`FLT`), so fault
scenarios reuse the compiled model instead of recompiling.

No Simulink? `rde_run('ground','engine','ref')` runs the same plant, sensor, avionics and
control code as a pure MATLAB simulation (also the back-to-back reference in the tests).

Remote job runner: `rde_agent start` runs scripts dropped into `_agent/inbox` and logs to
`_agent/outbox`. Do not open windows (e.g. `open_system`) from a job.

## Model architecture (top level drawn as Kawasaki 2022 Fig. 4 / Goto 2023 Fig. 4)

```
Operator/GSE ──► RocketSystem (timer, pyro power supply) ──────────────┐ arming permission, shots
     │                                                                   ▼
     └────────────► DES_Avionics ── MCU: CPU (Stateflow sequencer + abort monitor, code-gen target)
                       │                  FPGA (S/H, ADC, SMT / PCM framing)
                       └── CmdLatency ─► PDU (actuator relay, valve drivers, igniter firing,
                                              continuity check, E-stop)
                                │ drv
                                ▼
                     FeedSystem (Fig. 9) ──► RDE ──► Instrumentation (sensors, tubes, filters, IMU)
                                                 └──► Vehicle (flight / stand)
                     Telemeter_SMT, RATS_PCM: the recorded streams (live CSV/MAT + To Workspace)
```

* **RocketSystem / ignition authority** (Phase 4). Kawasaki 2022: the RDE "is ignited by
  pyrotechnic ignitors based on commands from the rocket system". The timer gives the arming
  permission, triggers the MCU sequence and fires igniter pair A at +2.0 s and pair B 1.0 s
  later through the pyro power supply; the MCU cannot inhibit those shots (paper default,
  `IGN_MODE = 0`). Hardware option `IGN_MODE = 1`: the MCU requests the shots and the PDU fires
  them only with the arm key on, the continuity check passed and no emergency stop.
* **PDU**: the actuator power relay closes only with the CPU's request and the arming
  permission (or manual mode), and opens on E-stop: RSa/RSb drop out, the pneumatic run valves
  close, the motor valves stop.
* **MCU CPU** (Stateflow): SAFE → ARMED → RUN {PRECHARGE → OX_OPEN → FUEL_OPEN → IGN_A → WAIT_A →
  IGN_B → BURN} → SHUTDOWN → VENT → COMPLETE, with MANUAL and ABORT. Generated as C for a
  generic ARM Cortex-M (`rde_codegen_controller`).
* **FeedSystem** (Kawasaki 2022 Fig. 9, one block per component) and **RDE** (one block per
  part: areas, chamber, nozzle, plenums f1/f2/O2, heat flux, wall stations, combustion logic).
* **Instrumentation + FPGA** (Phase 3): each low-speed channel goes port (2 mm hole + 1/4-inch
  tube, or thermocouple bead) → transducer (lag, static error, faults) → anti-alias filter →
  sample/hold at 819.2 Hz + 16-bit ADC → SMT frame. The analogue stages run at 102.4 kHz inside
  each frame, so whatever passes the tube and filter can alias. A fast pressure field (the
  detonation waves at their published speeds and counts, low-frequency unsteadiness, broadband)
  runs inside the model for the whole burn and feeds both the taps and the fast gauge p_cf,rde
  (AC-coupled, thermal-shock drift) and the wall vibrometer a_c,rde, recorded at 102.4 kHz. On
  the ground the temperature channels reach the record through a slow logging path (0.5 s
  holds), which is why the Fig. 9b temperatures are stair-stepped. 14 channel list:
  `rde_signal_names('meas')`; IMU: Xsens MTi-630 at the published position, 10 Hz.
* **Vehicle**: flight = free payload (389.5 kg, Iy 15.5 kg m²), thrust and exhaust-swirl torque;
  ground = test stand.

## The paper's processing, applied to the simulated records

| Paper | Script | What it uses |
|---|---|---|
| Eqs. 1-2 mass flow, Cm, Φ (Table 1, Fig. 9) | `rde_paper_massflow` | recorded p_t, T_t; CoolProp density |
| Wall heat flux, 1-D inverse conduction (Goto 2019, Fig. 9) | `rde_inverse_heatflux` | recorded wall TC; 1 ms, 2 mm, 200 ms windows |
| Detonation frequency, Figs. 11-12 | `rde_highrate` | PCM/RATS record 0.7-1.2 s after ignition |
| Thrust from the payload's motion, Eq. 6; F(p_c) Eqs. 7-8; Isp; Δv; spin-up (Fig. 13) | `rde_flight_perf` | IMU words, recorded p_c |
| Real-gas views: p-h, T-s, Z, Eq. 1 reconciliation; Cantera c*, T_ad | `rde_plot_props` | recorded p_t, T_t |

Plant truth is drawn thin dashed where it helps, and never enters a validation row.

## Outputs of a run (`runs/<time>_<scenario>/`)

`summary.txt`, `validation.txt|csv`, `daq_lowrate.csv` (SMT channels), `imu.csv`,
`heatflux.csv`, `pcm_rats_record.csv`, `physical.csv` (truth), `control.csv`, `events.csv`,
`highrate.mat`, `log.mat`, `live/` (smt, pcm, status CSV + MAT written during the run, and
`fast_engineering.mat` with the fast channels for the whole burn), `plots/` (Fig. 9, 11, 12, 13
style figures, sequence and avionics, performance, CoolProp/Cantera views).

## Where things are

| Folder | Contents |
|---|---|
| `params/` | `rde_scenario.m`, `rde_params.m`, `rde_params_daq.m` (sensor chains, fast field, telemetry, IMU, vehicle, avionics), `rde_fault_defaults.m` |
| `fcn/` | model code shared by Simulink and the reference sim (plant, engine parts, sensor-chain stages, timer, PDU, sequencer copy, vehicle) |
| `model/` | `build_rde_testbed.m`, `rde_build_feed.m`, `rde_build_engine.m`, `rde_build_daq.m`, generated `RDE_Testbed.slx` |
| `scripts/` | run, process, save, plot, validate, paper methods, live log, console, code generation, regression |
| `reference_data/` | digitised Fig. 9a/9b traces, wall temperatures, Table 1 and text values |
| `tests/` | `RDETestbedTests.m`, `baseline/` (regression baselines) |
| `docs/` | `calibration.md` (what was fitted, to what, how well; findings), `diagrams/`, `paper_figs/` |
| `codegen/` | generated CPU code, report, `compile_check.txt` |

## Scenarios

`ground`, `flight`, `coldflow`, `fault_nolight`, `fault_stuckA`, `fault_n2low`,
`fault_overpressure`, `fault_walltemp`, `fault_injector`, `fault_pcsensor`, `ground_mcu`,
`fault_estop`, `fault_ignopen`, `fault_ignopen_mcu`, `interactive` (opens the console).

## Abort codes

1 no light / flame-out · 2 overpressure · 3 backflow margin · 4 wall temperature · 5 actuation
pressure · 6 p_c sensor · 7 operator · 8 arming removed · 9 emergency stop · 10 igniter
continuity (MCU mode). Every limit must hold for 8 samples (~10 ms).

## Assumptions to know about

1. The valve that gives the 0.42 s O2 lead, stroke times, N2 regulator and hold pressures are
   inferred (not published).
2. C/C conductivity (15 W/mK) and TC lag (1.8 s) were fitted to the flight TC; the paper's own
   heat flux, re-derived by its inverse method from the simulated TC, agrees within 0.5-0.7
   MW/m² rms (docs/calibration.md).
3. Ground thrust is a prediction (the ground test measured none); separation by Summerfield.
4. c* efficiency 0.93: flight data imply ~4 % more; flight IMU thrust 483 N against 518 N.
5. Sensor tube lengths, conditioning filters, ADC resolution and the fast-gauge thermal drift
   are not published; values are labelled [asm] or [fit] in `params/rde_params_daq.m`.
6. The fast pressure field is a wave model, not CFD: shape, jitter and broadband are fitted to
   Figs. 11-12. Replace with a CFD-derived source when the 2-D solver is ready.
7. Flight wave mode is unknown; the swirl torque is taken in the spin-up direction (1.55 %).

## Sources

* Goto K. et al., Space Flight Demonstration of RDE Using Sounding Rocket S-520-31, JSR 60(1), 2023
* Kawasaki A. et al., Flight Demonstration of DES Using S-520-31: System Design, AIAA 2022-0229
* Itouyama N. et al., ... History from Development to Flight, AIAA 2022-0230
* Goto K. et al., Effective injector area of a RDE with impact of backflow, Shock Waves 31, 2021
* Goto K. et al., Propulsive Performance and Heating Environment of RDE with Various Nozzles, JPP 35(1), 2019
* Sawada S. et al., Torque around the axial direction on RDEs, JPP 38(1), 2021 (as cited in Goto 2023)
* Stark R., Flow Separation in Rocket Nozzles, AIAA 2005-3940
* PCB 113B26, PCB M353B18, Keller Series 21Y, Xsens MTi-630 datasheets
