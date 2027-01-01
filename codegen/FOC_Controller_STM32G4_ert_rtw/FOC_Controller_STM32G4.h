/*
 * File: FOC_Controller_STM32G4.h
 *
 * Code generated for Simulink model 'FOC_Controller_STM32G4'.
 *
 * Model version                  : 1.2
 * Simulink Coder version         : 24.2 (R2024b) 21-Jun-2024
 * C/C++ source code generated on : Fri Jan  1 22:15:15 2027
 *
 * Target selection: ert.tlc
 * Embedded hardware selection: ARM Compatible->ARM Cortex-M
 * Code generation objectives: Unspecified
 * Validation result: Not run
 */

#ifndef FOC_Controller_STM32G4_h_
#define FOC_Controller_STM32G4_h_
#ifndef FOC_Controller_STM32G4_COMMON_INCLUDES_
#define FOC_Controller_STM32G4_COMMON_INCLUDES_
#include "rtwtypes.h"
#endif                             /* FOC_Controller_STM32G4_COMMON_INCLUDES_ */

#include "FOC_Controller_STM32G4_types.h"

/* Macros for accessing real-time model data structure */
#ifndef rtmGetErrorStatus
#define rtmGetErrorStatus(rtm)         ((rtm)->errorStatus)
#endif

#ifndef rtmSetErrorStatus
#define rtmSetErrorStatus(rtm, val)    ((rtm)->errorStatus = (val))
#endif

/* Block signals (default storage) */
typedef struct {
  real32_T RT_id;                      /* '<Root>/RT_id' */
  real32_T RT_iq;                      /* '<Root>/RT_iq' */
  real32_T RT_we;                      /* '<Root>/RT_we' */
  real32_T fault_code;                 /* '<Root>/FOC_Safety_Supervisor' */
} B_FOC_Controller_STM32G4_T;

/* Block states (default storage) for system '<Root>' */
typedef struct {
  real32_T Int_spd_DSTATE;             /* '<S3>/Int_spd' */
  real32_T RT_id_Buffer0;              /* '<Root>/RT_id' */
  real32_T RT_iq_Buffer0;              /* '<Root>/RT_iq' */
  real32_T RT_we_Buffer0;              /* '<Root>/RT_we' */
  real32_T int_d;                      /* '<Root>/FOC_10kHz_FastISR' */
  real32_T int_q;                      /* '<Root>/FOC_10kHz_FastISR' */
  real32_T ua_z1;                      /* '<Root>/FOC_10kHz_FastISR' */
  real32_T ub_z1;                      /* '<Root>/FOC_10kHz_FastISR' */
  int32_T cnt;                         /* '<Root>/FOC_Safety_Supervisor' */
  uint8_T is_active_c3_FOC_Controller_STM;/* '<Root>/FOC_Safety_Supervisor' */
  uint8_T is_c3_FOC_Controller_STM32G4;/* '<Root>/FOC_Safety_Supervisor' */
} DW_FOC_Controller_STM32G4_T;

/* External inputs (root inport signals with default storage) */
typedef struct {
  real32_T n_ref_rpm;                  /* '<Root>/n_ref_rpm' */
  real32_T n_fb_rpm;                   /* '<Root>/n_fb_rpm' */
  real32_T Udc_meas;                   /* '<Root>/Udc_meas' */
  real32_T hw_trip;                    /* '<Root>/hw_trip' */
  real32_T cmd_run;                    /* '<Root>/cmd_run' */
  real32_T ia_adc;                     /* '<Root>/ia_adc' */
  real32_T ib_adc;                     /* '<Root>/ib_adc' */
  real32_T ic_adc;                     /* '<Root>/ic_adc' */
  real32_T theta_e_rad;                /* '<Root>/theta_e_rad' */
} ExtU_FOC_Controller_STM32G4_T;

/* External outputs (root outports fed by signals with default storage) */
typedef struct {
  real32_T u_alpha_cmd;                /* '<Root>/u_alpha_cmd' */
  real32_T u_beta_cmd;                 /* '<Root>/u_beta_cmd' */
  real32_T pwm_en;                     /* '<Root>/pwm_en' */
  real32_T state_id;                   /* '<Root>/state_id' */
  real32_T fault_code;                 /* '<Root>/fault_code' */
  real32_T id_fb;                      /* '<Root>/id_fb' */
  real32_T iq_fb;                      /* '<Root>/iq_fb' */
} ExtY_FOC_Controller_STM32G4_T;

/* Real-time Model Data Structure */
struct tag_RTM_FOC_Controller_STM32G_T {
  const char_T * volatile errorStatus;

  /*
   * Timing:
   * The following substructure contains information regarding
   * the timing information for the model.
   */
  struct {
    struct {
      uint8_T TID[2];
    } TaskCounters;
  } Timing;
};

/* Block signals (default storage) */
extern B_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_B;

/* Block states (default storage) */
extern DW_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_DW;

/* External inputs (root inport signals with default storage) */
extern ExtU_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_U;

/* External outputs (root outports fed by signals with default storage) */
extern ExtY_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_Y;

/* Model entry point functions */
extern void FOC_Controller_STM32G4_initialize(void);
extern void FOC_Controller_STM32G4_step(void);
extern void FOC_Controller_STM32G4_terminate(void);

/* Real-time Model object */
extern RT_MODEL_FOC_Controller_STM32_T *const FOC_Controller_STM32G4_M;

/*-
 * The generated code includes comments that allow you to trace directly
 * back to the appropriate location in the model.  The basic format
 * is <system>/block_name, where system is the system number (uniquely
 * assigned by Simulink) and block_name is the name of the block.
 *
 * Use the MATLAB hilite_system command to trace the generated code back
 * to the model.  For example,
 *
 * hilite_system('<S3>')    - opens system 3
 * hilite_system('<S3>/Kp') - opens and selects block Kp which resides in S3
 *
 * Here is the system hierarchy for this model
 *
 * '<Root>' : 'FOC_Controller_STM32G4'
 * '<S1>'   : 'FOC_Controller_STM32G4/FOC_10kHz_FastISR'
 * '<S2>'   : 'FOC_Controller_STM32G4/FOC_Safety_Supervisor'
 * '<S3>'   : 'FOC_Controller_STM32G4/M06_Speed_PI_Discrete'
 */
#endif                                 /* FOC_Controller_STM32G4_h_ */

/*
 * File trailer for generated code.
 *
 * [EOF]
 */
