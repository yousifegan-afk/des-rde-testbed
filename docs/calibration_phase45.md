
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
  logging chain, the same order as the paper's REFPROP-based uncertainty.
* Regression baselines for ground and flight in tests/baseline: key numbers (abort, burn time,
  p_c, Eq. 2 flow and phi, Cm, peak TC, detonation peak, IMU thrust and Isp, validation count)
  with stated tolerances, so a behaviour change shows up as a named number.
* Fault settings are the tunable struct FLT, so fault scenarios reuse the compiled model. The
  Phase 4 fault runs (E-stop, igniter faults) took 70-100 s of wall time each, run back to back
  after a ground run.
