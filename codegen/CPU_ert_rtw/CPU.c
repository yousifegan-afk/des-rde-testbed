/*
 * Academic License - for use in teaching, academic research, and meeting
 * course requirements at degree granting institutions only.  Not for
 * government, commercial, or other organizational use.
 *
 * File: CPU.c
 *
 * Code generated for Simulink model 'CPU'.
 *
 * Model version                  : 1.1
 * Simulink Coder version         : 26.1 (R2026a) 20-Nov-2025
 * C/C++ source code generated on : Tue Oct 13 15:01:05 2026
 *
 * Target selection: ert.tlc
 * Embedded hardware selection: ARM Compatible->ARM Cortex-M
 * Code generation objectives: Unspecified
 * Validation result: Not run
 */

#include "CPU.h"
#include "rtwtypes.h"
#include <math.h>

/* Named constants for Chart: '<S1>/Sequencer' */
#define CPU_IN_ABORT                   ((uint8_T)1U)
#define CPU_IN_ARMED                   ((uint8_T)2U)
#define CPU_IN_BURN                    ((uint8_T)1U)
#define CPU_IN_COMPLETE                ((uint8_T)3U)
#define CPU_IN_FUEL_OPEN               ((uint8_T)2U)
#define CPU_IN_IGN_A                   ((uint8_T)3U)
#define CPU_IN_IGN_B                   ((uint8_T)4U)
#define CPU_IN_MANUAL                  ((uint8_T)4U)
#define CPU_IN_NO_ACTIVE_CHILD         ((uint8_T)0U)
#define CPU_IN_OX_OPEN                 ((uint8_T)5U)
#define CPU_IN_PRECHARGE               ((uint8_T)6U)
#define CPU_IN_RUN                     ((uint8_T)5U)
#define CPU_IN_SAFE                    ((uint8_T)6U)
#define CPU_IN_SHUTDOWN                ((uint8_T)7U)
#define CPU_IN_VENT                    ((uint8_T)8U)
#define CPU_IN_WAIT_A                  ((uint8_T)7U)

/* Block signals (default storage) */
B_CPU_T CPU_B;

/* Block states (default storage) */
DW_CPU_T CPU_DW;

/* External inputs (root inport signals with default storage) */
ExtU_CPU_T CPU_U;

/* External outputs (root outports fed by signals with default storage) */
ExtY_CPU_T CPU_Y;

/* Real-time model */
static RT_MODEL_CPU_T CPU_M_;
RT_MODEL_CPU_T *const CPU_M = &CPU_M_;

/* Forward declaration for local functions */
static void CPU_RUN(const real_T *CodeDelay);

/* Function for Chart: '<S1>/Sequencer' */
static void CPU_RUN(const real_T *CodeDelay)
{
  int32_T i;
  boolean_T guard1;

  /* Inport: '<Root>/op' */
  /* :  sf_internal_predicateOutput = 0 | (estop > 0.5); */
  guard1 = false;
  if (CPU_U.op[11] > 0.5) {
    /* :  abort_out = 9; */
    CPU_B.abort_out = 9.0;
    guard1 = true;

    /* :  sf_internal_predicateOutput = 0 | (abort_op > 0.5); */
  } else if (CPU_U.op[2] > 0.5) {
    /* :  abort_out = 7; */
    CPU_B.abort_out = 7.0;
    guard1 = true;

    /* :  sf_internal_predicateOutput = 0 | (abort_code > 0.5); */
  } else if (*CodeDelay > 0.5) {
    /* :  abort_out = abort_code; */
    CPU_B.abort_out = *CodeDelay;
    guard1 = true;

    /* :  sf_internal_predicateOutput = 0 | (arm < 0.5); */
  } else if (CPU_U.op[0] < 0.5) {
    /* :  abort_out = 8; */
    CPU_B.abort_out = 8.0;
    guard1 = true;
  } else {
    /* :  tb = tb + Ts_ctrl*burn_window; */
    CPU_B.tb += 0.001220703125 * CPU_B.burn_window;
    switch (CPU_DW.is_RUN) {
     case CPU_IN_BURN:
      CPU_B.ignB = 0.0;
      CPU_B.sid = 7.0;

      /* Inport: '<Root>/meas' */
      /* :  sf_internal_predicateOutput = 0 | (after(seq_t_lchk,sec) && pc_meas < lim_pc_light); */
      if ((CPU_DW.temporalCounter_i1 >= 123U) && (CPU_U.meas[7] < 150000.0)) {
        /* :  abort_out = 1; */
        CPU_B.abort_out = 1.0;
        CPU_DW.is_RUN = CPU_IN_NO_ACTIVE_CHILD;
        CPU_DW.is_c4_CPU = CPU_IN_ABORT;

        /* :  vcmd(:) = 0; */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  ignA = 0; */
        CPU_B.ignA = 0.0;

        /* :  ignB = 0; */
        /* :  burn_window = 0; */
        CPU_B.burn_window = 0.0;

        /* :  act = 1; */
        CPU_B.act = 1.0;

        /* :  sid = 9; */
        CPU_B.sid = 9.0;

        /* :  sf_internal_predicateOutput = 0 | (after(seq_t_burnrest,sec)); */
      } else if (CPU_DW.temporalCounter_i1 >= 4056U) {
        CPU_DW.is_RUN = CPU_IN_NO_ACTIVE_CHILD;
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_c4_CPU = CPU_IN_SHUTDOWN;

        /* :  vcmd(1:6) = 0; */
        for (i = 0; i < 6; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  ignA = 0; */
        CPU_B.ignA = 0.0;

        /* :  ignB = 0; */
        /* :  burn_window = 0; */
        CPU_B.burn_window = 0.0;

        /* :  sid = 8; */
        CPU_B.sid = 8.0;
      }

      /* End of Inport: '<Root>/meas' */
      break;

     case CPU_IN_FUEL_OPEN:
      CPU_B.sid = 5.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_dt_ign,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 959U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_IGN_A;

        /* :  ignA = 1; */
        CPU_B.ignA = 1.0;

        /* :  burn_window = 1; */
        CPU_B.burn_window = 1.0;

        /* :  tb = 0; */
        CPU_B.tb = 0.0;

        /* :  sid = 6; */
        CPU_B.sid = 6.0;
      }
      break;

     case CPU_IN_IGN_A:
      CPU_B.ignA = 1.0;
      CPU_B.sid = 6.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_t_pulse,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 41U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_WAIT_A;

        /* :  ignA = 0; */
        CPU_B.ignA = 0.0;

        /* :  sid = 6; */
      }
      break;

     case CPU_IN_IGN_B:
      CPU_B.ignB = 1.0;
      CPU_B.sid = 7.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_t_pulse,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 41U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_BURN;

        /* :  ignB = 0; */
        CPU_B.ignB = 0.0;

        /* :  sid = 7; */
      }
      break;

     case CPU_IN_OX_OPEN:
      CPU_B.sid = 4.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_dt_fuel,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 345U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_FUEL_OPEN;

        /* :  vcmd(3) = 1; */
        CPU_B.vcmd[2] = 1.0;

        /* :  vcmd(4) = 1; */
        CPU_B.vcmd[3] = 1.0;

        /* :  sid = 5; */
        CPU_B.sid = 5.0;
      }
      break;

     case CPU_IN_PRECHARGE:
      CPU_B.sid = 3.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_dt_ox,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 336U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_OX_OPEN;

        /* :  vcmd(5) = 1; */
        CPU_B.vcmd[4] = 1.0;

        /* :  vcmd(6) = 1; */
        CPU_B.vcmd[5] = 1.0;

        /* :  sid = 4; */
        CPU_B.sid = 4.0;
      }
      break;

     default:
      /* case IN_WAIT_A: */
      CPU_B.ignA = 0.0;
      CPU_B.sid = 6.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_dt_B,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 779U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_IGN_B;

        /* :  ignB = 1; */
        CPU_B.ignB = 1.0;

        /* :  sid = 7; */
        CPU_B.sid = 7.0;
      }
      break;
    }
  }

  if (guard1) {
    CPU_DW.is_RUN = CPU_IN_NO_ACTIVE_CHILD;
    CPU_DW.is_c4_CPU = CPU_IN_ABORT;

    /* :  vcmd(:) = 0; */
    for (i = 0; i < 7; i++) {
      CPU_B.vcmd[i] = 0.0;
    }

    /* :  ignA = 0; */
    CPU_B.ignA = 0.0;

    /* :  ignB = 0; */
    CPU_B.ignB = 0.0;

    /* :  burn_window = 0; */
    CPU_B.burn_window = 0.0;

    /* :  act = 1; */
    CPU_B.act = 1.0;

    /* :  sid = 9; */
    CPU_B.sid = 9.0;
  }

  /* End of Inport: '<Root>/op' */
}

/* Model step function */
void CPU_step(void)
{
  real_T st_cnt;
  int32_T i;
  int32_T k;
  int8_T trip[6];
  boolean_T c;
  boolean_T guard1;

  /* Outputs for Atomic SubSystem: '<Root>/CPU' */
  /* Chart: '<S1>/Sequencer' incorporates:
   *  Inport: '<Root>/op'
   *  UnitDelay: '<S1>/CodeDelay'
   */
  if (CPU_DW.temporalCounter_i1 < MAX_uint32_T) {
    CPU_DW.temporalCounter_i1++;
  }

  if (CPU_DW.is_active_c4_CPU == 0) {
    CPU_DW.is_active_c4_CPU = 1U;
    CPU_DW.is_c4_CPU = CPU_IN_SAFE;

    /* :  vcmd(:) = 0; */
    for (i = 0; i < 7; i++) {
      CPU_B.vcmd[i] = 0.0;
    }

    /* :  ignA = 0; */
    CPU_B.ignA = 0.0;

    /* :  ignB = 0; */
    CPU_B.ignB = 0.0;

    /* :  burn_window = 0; */
    CPU_B.burn_window = 0.0;

    /* :  act = 0; */
    CPU_B.act = 0.0;

    /* :  abort_out = 0; */
    CPU_B.abort_out = 0.0;

    /* :  tb = 0; */
    CPU_B.tb = 0.0;

    /* :  sid = 0; */
    CPU_B.sid = 0.0;
  } else {
    guard1 = false;
    switch (CPU_DW.is_c4_CPU) {
     case CPU_IN_ABORT:
      CPU_B.ignA = 0.0;
      CPU_B.ignB = 0.0;
      CPU_B.act = 1.0;
      CPU_B.sid = 9.0;

      /* :  sf_internal_predicateOutput = 0 | (arm < 0.5 && abort_op < 0.5 && estop < 0.5); */
      if ((CPU_U.op[0] < 0.5) && (CPU_U.op[2] < 0.5) && (CPU_U.op[11] < 0.5)) {
        CPU_DW.is_c4_CPU = CPU_IN_SAFE;

        /* :  vcmd(:) = 0; */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  ignA = 0; */
        /* :  ignB = 0; */
        /* :  burn_window = 0; */
        CPU_B.burn_window = 0.0;

        /* :  act = 0; */
        CPU_B.act = 0.0;

        /* :  abort_out = 0; */
        CPU_B.abort_out = 0.0;

        /* :  tb = 0; */
        CPU_B.tb = 0.0;

        /* :  sid = 0; */
        CPU_B.sid = 0.0;
      }
      break;

     case CPU_IN_ARMED:
      CPU_B.act = 1.0;
      CPU_B.sid = 2.0;

      /* :  sf_internal_predicateOutput = 0 | (estop > 0.5); */
      if (CPU_U.op[11] > 0.5) {
        /* :  abort_out = 9; */
        CPU_B.abort_out = 9.0;
        guard1 = true;

        /* :  sf_internal_predicateOutput = 0 | (arm < 0.5); */
      } else if (CPU_U.op[0] < 0.5) {
        CPU_DW.is_c4_CPU = CPU_IN_SAFE;

        /* :  vcmd(:) = 0; */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  ignA = 0; */
        CPU_B.ignA = 0.0;

        /* :  ignB = 0; */
        CPU_B.ignB = 0.0;

        /* :  burn_window = 0; */
        CPU_B.burn_window = 0.0;

        /* :  act = 0; */
        CPU_B.act = 0.0;

        /* :  abort_out = 0; */
        CPU_B.abort_out = 0.0;

        /* :  tb = 0; */
        CPU_B.tb = 0.0;

        /* :  sid = 0; */
        CPU_B.sid = 0.0;

        /* :  sf_internal_predicateOutput = 0 | (fire > 0.5 && ign_mode > 0.5 && cont_ok < 0.5); */
      } else if ((CPU_U.op[1] > 0.5) && (CPU_U.op[12] > 0.5) && (CPU_U.cont_ok <
                  0.5)) {
        /* :  abort_out = 10; */
        CPU_B.abort_out = 10.0;
        guard1 = true;

        /* :  sf_internal_predicateOutput = 0 | (fire > 0.5 && pact_meas >= lim_p_act_min); */
      } else if ((CPU_U.op[1] > 0.5) && (CPU_U.meas[11] >= 400000.0)) {
        CPU_DW.is_c4_CPU = CPU_IN_RUN;
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_RUN = CPU_IN_PRECHARGE;

        /* :  vcmd(1) = 1; */
        CPU_B.vcmd[0] = 1.0;

        /* :  vcmd(2) = 1; */
        CPU_B.vcmd[1] = 1.0;

        /* :  sid = 3; */
        CPU_B.sid = 3.0;

        /* :  sf_internal_predicateOutput = 0 | (fire > 0.5); */
      } else if (CPU_U.op[1] > 0.5) {
        /* :  abort_out = 5; */
        CPU_B.abort_out = 5.0;
        guard1 = true;
      }
      break;

     case CPU_IN_COMPLETE:
      CPU_B.sid = 11.0;

      /* :  sf_internal_predicateOutput = 0 | (arm < 0.5); */
      if (CPU_U.op[0] < 0.5) {
        CPU_DW.is_c4_CPU = CPU_IN_SAFE;

        /* :  vcmd(:) = 0; */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  ignA = 0; */
        CPU_B.ignA = 0.0;

        /* :  ignB = 0; */
        CPU_B.ignB = 0.0;

        /* :  burn_window = 0; */
        CPU_B.burn_window = 0.0;

        /* :  act = 0; */
        CPU_B.act = 0.0;

        /* :  abort_out = 0; */
        CPU_B.abort_out = 0.0;

        /* :  tb = 0; */
        CPU_B.tb = 0.0;

        /* :  sid = 0; */
        CPU_B.sid = 0.0;
      }
      break;

     case CPU_IN_MANUAL:
      CPU_B.act = 1.0;
      CPU_B.sid = 1.0;

      /* :  sf_internal_predicateOutput = 0 | (manual < 0.5); */
      if (CPU_U.op[3] < 0.5) {
        CPU_DW.is_c4_CPU = CPU_IN_SAFE;

        /* :  vcmd(:) = 0; */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  ignA = 0; */
        CPU_B.ignA = 0.0;

        /* :  ignB = 0; */
        CPU_B.ignB = 0.0;

        /* :  burn_window = 0; */
        CPU_B.burn_window = 0.0;

        /* :  act = 0; */
        CPU_B.act = 0.0;

        /* :  abort_out = 0; */
        CPU_B.abort_out = 0.0;

        /* :  tb = 0; */
        CPU_B.tb = 0.0;

        /* :  sid = 0; */
        CPU_B.sid = 0.0;
      } else {
        /* :  vcmd(:) = man_cmd(:); */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = CPU_U.op[i + 4];
        }
      }
      break;

     case CPU_IN_RUN:
      CPU_RUN(&CPU_DW.CodeDelay_DSTATE);
      break;

     case CPU_IN_SAFE:
      CPU_B.ignA = 0.0;
      CPU_B.ignB = 0.0;
      CPU_B.act = 0.0;
      CPU_B.sid = 0.0;

      /* :  sf_internal_predicateOutput = 0 | (manual > 0.5 && arm < 0.5); */
      if ((CPU_U.op[3] > 0.5) && (CPU_U.op[0] < 0.5)) {
        CPU_DW.is_c4_CPU = CPU_IN_MANUAL;

        /* :  act = 1; */
        CPU_B.act = 1.0;

        /* :  sid = 1; */
        CPU_B.sid = 1.0;

        /* :  sf_internal_predicateOutput = 0 | (arm > 0.5); */
      } else if (CPU_U.op[0] > 0.5) {
        CPU_DW.is_c4_CPU = CPU_IN_ARMED;

        /* :  vcmd(:) = 0; */
        for (i = 0; i < 7; i++) {
          CPU_B.vcmd[i] = 0.0;
        }

        /* :  act = 1; */
        CPU_B.act = 1.0;

        /* :  sid = 2; */
        CPU_B.sid = 2.0;
      }
      break;

     case CPU_IN_SHUTDOWN:
      CPU_B.ignA = 0.0;
      CPU_B.ignB = 0.0;
      CPU_B.sid = 8.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_t_vent_delay,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 1639U) {
        CPU_DW.temporalCounter_i1 = 0U;
        CPU_DW.is_c4_CPU = CPU_IN_VENT;

        /* :  vcmd(7) = 1; */
        CPU_B.vcmd[6] = 1.0;

        /* :  sid = 10; */
        CPU_B.sid = 10.0;
      }
      break;

     default:
      /* case IN_VENT: */
      CPU_B.sid = 10.0;

      /* :  sf_internal_predicateOutput = 0 | (after(seq_t_vent,sec)); */
      if (CPU_DW.temporalCounter_i1 >= 2458U) {
        CPU_DW.is_c4_CPU = CPU_IN_COMPLETE;

        /* :  vcmd(7) = 0; */
        CPU_B.vcmd[6] = 0.0;

        /* :  sid = 11; */
        CPU_B.sid = 11.0;
      }
      break;
    }

    if (guard1) {
      CPU_DW.is_c4_CPU = CPU_IN_ABORT;

      /* :  vcmd(:) = 0; */
      for (i = 0; i < 7; i++) {
        CPU_B.vcmd[i] = 0.0;
      }

      /* :  ignA = 0; */
      CPU_B.ignA = 0.0;

      /* :  ignB = 0; */
      CPU_B.ignB = 0.0;

      /* :  burn_window = 0; */
      CPU_B.burn_window = 0.0;

      /* :  act = 1; */
      /* :  sid = 9; */
      CPU_B.sid = 9.0;
    }
  }

  /* End of Chart: '<S1>/Sequencer' */

  /* MATLAB Function: '<S1>/AbortMonitor' incorporates:
   *  Inport: '<Root>/meas'
   */
  /* :  if isempty(st) */
  /* :  [code, st] = rde_abort_step(meas, burn_window, tb, sid, st, LIM); */
  /* 'rde_abort_step:7' pc = meas(8); */
  /* 'rde_abort_step:7' pf = 0.5*(meas(5)+meas(6)); */
  /* 'rde_abort_step:7' po = meas(7); */
  /* 'rde_abort_step:8' Tw = max(meas(10), meas(11)); */
  /* 'rde_abort_step:8' pact = meas(12); */
  /* 'rde_abort_step:9' running = sid >= 3 && sid <= 7; */
  /* 'rde_abort_step:10' trip = zeros(6,1); */
  for (i = 0; i < 6; i++) {
    trip[i] = 0;
  }

  /* 'rde_abort_step:11' if burn_window > 0.5 */
  if (CPU_B.burn_window > 0.5) {
    /* 'rde_abort_step:12' trip(2) = pc > L.pc_max; */
    trip[1] = (int8_T)(CPU_U.meas[7] > 450000.0);

    /* 'rde_abort_step:13' if t_burn > L.t_arm_ratio && pc > L.pc_light */
    if ((CPU_B.tb > 0.3) && (CPU_U.meas[7] > 150000.0)) {
      /* 'rde_abort_step:14' trip(3) = (pf/pc < L.ple_ratio_min) || (po/pc < L.ple_ratio_min); */
      if ((CPU_U.meas[4] + CPU_U.meas[5]) * 0.5 / CPU_U.meas[7] < 1.3) {
        c = true;
      } else {
        c = (CPU_U.meas[6] / CPU_U.meas[7] < 1.3);
      }

      trip[2] = (int8_T)c;
    }

    /* 'rde_abort_step:16' trip(6) = pc < 0 || pc > 0.99e6; */
    trip[5] = (int8_T)((CPU_U.meas[7] < 0.0) || (CPU_U.meas[7] > 990000.0));
  }

  /* 'rde_abort_step:18' trip(4) = Tw > L.Tw_max; */
  trip[3] = (int8_T)(fmax(CPU_U.meas[9], CPU_U.meas[10]) > 1600.0);

  /* 'rde_abort_step:19' if running */
  if ((CPU_B.sid >= 3.0) && (CPU_B.sid <= 7.0)) {
    /* 'rde_abort_step:20' trip(5) = pact < L.p_act_min; */
    trip[4] = (int8_T)(CPU_U.meas[11] < 400000.0);
  }

  /* 'rde_abort_step:22' code = 0; */
  i = 0;

  /* 'rde_abort_step:23' for k = 2:6 */
  for (k = 0; k < 5; k++) {
    /* 'rde_abort_step:24' if trip(k) > 0.5 */
    if (trip[k + 1] > 0.5) {
      /* 'rde_abort_step:25' st.cnt(k) = st.cnt(k) + 1; */
      st_cnt = CPU_DW.st.cnt[k + 1] + 1.0;
      CPU_DW.st.cnt[k + 1] = st_cnt;
    } else {
      /* 'rde_abort_step:26' else */
      /* 'rde_abort_step:27' st.cnt(k) = 0; */
      st_cnt = 0.0;
      CPU_DW.st.cnt[k + 1] = 0.0;
    }

    /* 'rde_abort_step:29' if code == 0 && st.cnt(k) >= L.n_persist */
    if ((i == 0) && (st_cnt >= 8.0)) {
      /* 'rde_abort_step:30' code = k; */
      i = k + 2;
    }
  }

  /* Update for UnitDelay: '<S1>/CodeDelay' incorporates:
   *  MATLAB Function: '<S1>/AbortMonitor'
   */
  CPU_DW.CodeDelay_DSTATE = i;

  /* End of Outputs for SubSystem: '<Root>/CPU' */

  /* Outport: '<Root>/ctrl' */
  for (i = 0; i < 7; i++) {
    CPU_Y.ctrl[i] = CPU_B.vcmd[i];
  }

  CPU_Y.ctrl[7] = CPU_B.ignA;
  CPU_Y.ctrl[8] = CPU_B.ignB;
  CPU_Y.ctrl[9] = CPU_B.sid;
  CPU_Y.ctrl[10] = CPU_B.abort_out;
  CPU_Y.ctrl[11] = CPU_B.burn_window;
  CPU_Y.ctrl[12] = CPU_B.act;

  /* End of Outport: '<Root>/ctrl' */
}

/* Model initialize function */
void CPU_initialize(void)
{
  /* :  , */
  /* :  st = rde_abort_init(); */
}

/* Model terminate function */
void CPU_terminate(void)
{
  /* (no terminate code required) */
}

/*
 * File trailer for generated code.
 *
 * [EOF]
 */
