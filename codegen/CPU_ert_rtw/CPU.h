/*
 * Academic License - for use in teaching, academic research, and meeting
 * course requirements at degree granting institutions only.  Not for
 * government, commercial, or other organizational use.
 *
 * File: CPU.h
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

#ifndef CPU_h_
#define CPU_h_
#ifndef CPU_COMMON_INCLUDES_
#define CPU_COMMON_INCLUDES_
#include "rtwtypes.h"
#include "math.h"
#endif                                 /* CPU_COMMON_INCLUDES_ */

#include "CPU_types.h"

/* Macros for accessing real-time model data structure */
#ifndef rtmGetErrorStatus
#define rtmGetErrorStatus(rtm)         ((rtm)->errorStatus)
#endif

#ifndef rtmSetErrorStatus
#define rtmSetErrorStatus(rtm, val)    ((rtm)->errorStatus = (val))
#endif

/* Block signals (default storage) */
typedef struct {
  real_T vcmd[7];                      /* '<S1>/Sequencer' */
  real_T ignA;                         /* '<S1>/Sequencer' */
  real_T ignB;                         /* '<S1>/Sequencer' */
  real_T sid;                          /* '<S1>/Sequencer' */
  real_T abort_out;                    /* '<S1>/Sequencer' */
  real_T burn_window;                  /* '<S1>/Sequencer' */
  real_T act;                          /* '<S1>/Sequencer' */
  real_T tb;                           /* '<S1>/Sequencer' */
} B_CPU_T;

/* Block states (default storage) for system '<Root>' */
typedef struct {
  sykPZXVtfcFlaH4NzB0yJkC_CPU_T st;    /* '<S1>/AbortMonitor' */
  real_T CodeDelay_DSTATE;             /* '<S1>/CodeDelay' */
  uint32_T temporalCounter_i1;         /* '<S1>/Sequencer' */
  uint8_T is_active_c4_CPU;            /* '<S1>/Sequencer' */
  uint8_T is_c4_CPU;                   /* '<S1>/Sequencer' */
  uint8_T is_RUN;                      /* '<S1>/Sequencer' */
} DW_CPU_T;

/* External inputs (root inport signals with default storage) */
typedef struct {
  real_T op[13];                       /* '<Root>/op' */
  real_T meas[14];                     /* '<Root>/meas' */
  real_T cont_ok;                      /* '<Root>/cont_ok' */
} ExtU_CPU_T;

/* External outputs (root outports fed by signals with default storage) */
typedef struct {
  real_T ctrl[13];                     /* '<Root>/ctrl' */
} ExtY_CPU_T;

/* Real-time Model Data Structure */
struct tag_RTM_CPU_T {
  const char_T * volatile errorStatus;
};

/* Block signals (default storage) */
extern B_CPU_T CPU_B;

/* Block states (default storage) */
extern DW_CPU_T CPU_DW;

/* External inputs (root inport signals with default storage) */
extern ExtU_CPU_T CPU_U;

/* External outputs (root outports fed by signals with default storage) */
extern ExtY_CPU_T CPU_Y;

/* Model entry point functions */
extern void CPU_initialize(void);
extern void CPU_step(void);
extern void CPU_terminate(void);

/* Real-time Model object */
extern RT_MODEL_CPU_T *const CPU_M;

/*-
 * The generated code includes comments that allow you to trace directly
 * back to the appropriate location in the model.  The basic format
 * is <system>/block_name, where system is the system number (uniquely
 * assigned by Simulink) and block_name is the name of the block.
 *
 * Note that this particular code originates from a subsystem build,
 * and has its own system numbers different from the parent model.
 * Refer to the system hierarchy for this subsystem below, and use the
 * MATLAB hilite_system command to trace the generated code back
 * to the parent model.  For example,
 *
 * hilite_system('RDE_Testbed/DES_Avionics/MCU/CPU')    - opens subsystem RDE_Testbed/DES_Avionics/MCU/CPU
 * hilite_system('RDE_Testbed/DES_Avionics/MCU/CPU/Kp') - opens and selects block Kp
 *
 * Here is the system hierarchy for this model
 *
 * '<Root>' : 'RDE_Testbed/DES_Avionics/MCU'
 * '<S1>'   : 'RDE_Testbed/DES_Avionics/MCU/CPU'
 * '<S2>'   : 'RDE_Testbed/DES_Avionics/MCU/CPU/AbortMonitor'
 * '<S3>'   : 'RDE_Testbed/DES_Avionics/MCU/CPU/Sequencer'
 */
#endif                                 /* CPU_h_ */

/*
 * File trailer for generated code.
 *
 * [EOF]
 */
