/*
 * File: FOC_Controller_STM32G4.c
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

#include "FOC_Controller_STM32G4.h"
#include "rtwtypes.h"
#include <math.h>

/* Named constants for Chart: '<Root>/FOC_Safety_Supervisor' */
#define FOC_Controller_STM32G4_IN_INIT ((uint8_T)3U)
#define FOC_Controller_STM32G4_IN_RUN  ((uint8_T)5U)
#define FOC_Controller_STM_IN_ADC_CALIB ((uint8_T)1U)
#define FOC_Controller_ST_IN_FAULT_SAFE ((uint8_T)2U)
#define FOC_Controller_S_IN_ROTOR_ALIGN ((uint8_T)4U)

/* Block signals (default storage) */
B_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_B;

/* Block states (default storage) */
DW_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_DW;

/* External inputs (root inport signals with default storage) */
ExtU_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_U;

/* External outputs (root outports fed by signals with default storage) */
ExtY_FOC_Controller_STM32G4_T FOC_Controller_STM32G4_Y;

/* Real-time model */
static RT_MODEL_FOC_Controller_STM32_T FOC_Controller_STM32G4_M_;
RT_MODEL_FOC_Controller_STM32_T *const FOC_Controller_STM32G4_M =
  &FOC_Controller_STM32G4_M_;
static void rate_scheduler(void);

/*
 *         This function updates active task flag for each subrate.
 *         The function is called at model base rate, hence the
 *         generated code self-manages all its subrates.
 */
static void rate_scheduler(void)
{
  /* Compute which subrates run during the next base time step.  Subrates
   * are an integer multiple of the base rate counter.  Therefore, the subtask
   * counter is reset when it reaches its limit (zero means run).
   */
  (FOC_Controller_STM32G4_M->Timing.TaskCounters.TID[1])++;
  if ((FOC_Controller_STM32G4_M->Timing.TaskCounters.TID[1]) > 9) {/* Sample time: [0.001s, 0.0s] */
    FOC_Controller_STM32G4_M->Timing.TaskCounters.TID[1] = 0;
  }
}

/* Model step function */
void FOC_Controller_STM32G4_step(void)
{
  int32_T rtb_align_id_ref;
  int32_T rtb_run_en;
  real32_T ct;
  real32_T i_alpha;
  real32_T i_beta;
  real32_T sc_a;
  real32_T st;
  real32_T umag;
  boolean_T guard1;
  boolean_T guard2;
  boolean_T guard3;
  boolean_T tmp;

  /* RateTransition: '<Root>/RT_id' */
  tmp = (FOC_Controller_STM32G4_M->Timing.TaskCounters.TID[1] == 0);
  if (tmp) {
    /* RateTransition: '<Root>/RT_id' */
    FOC_Controller_STM32G4_B.RT_id = FOC_Controller_STM32G4_DW.RT_id_Buffer0;

    /* RateTransition: '<Root>/RT_iq' */
    FOC_Controller_STM32G4_B.RT_iq = FOC_Controller_STM32G4_DW.RT_iq_Buffer0;

    /* RateTransition: '<Root>/RT_we' */
    FOC_Controller_STM32G4_B.RT_we = FOC_Controller_STM32G4_DW.RT_we_Buffer0;
  }

  /* End of RateTransition: '<Root>/RT_id' */

  /* MATLAB Function: '<Root>/FOC_10kHz_FastISR' incorporates:
   *  Inport: '<Root>/ia_adc'
   *  Inport: '<Root>/ib_adc'
   *  Inport: '<Root>/ic_adc'
   *  Inport: '<Root>/theta_e_rad'
   */
  i_alpha = ((FOC_Controller_STM32G4_U.ia_adc - 0.5F *
              FOC_Controller_STM32G4_U.ib_adc) - 0.5F *
             FOC_Controller_STM32G4_U.ic_adc) * 0.666666687F;
  i_beta = (FOC_Controller_STM32G4_U.ib_adc - FOC_Controller_STM32G4_U.ic_adc) *
    0.577350318F;
  ct = cosf(FOC_Controller_STM32G4_U.theta_e_rad);
  st = sinf(FOC_Controller_STM32G4_U.theta_e_rad);
  FOC_Controller_STM32G4_Y.id_fb = ct * i_alpha + st * i_beta;
  FOC_Controller_STM32G4_Y.iq_fb = -st * i_alpha + ct * i_beta;
  i_alpha = FOC_Controller_STM32G4_B.RT_id - FOC_Controller_STM32G4_Y.id_fb;
  st = FOC_Controller_STM32G4_B.RT_iq - FOC_Controller_STM32G4_Y.iq_fb;
  i_beta = (8.5F * i_alpha + FOC_Controller_STM32G4_DW.int_d) -
    FOC_Controller_STM32G4_B.RT_we * 0.0085F * FOC_Controller_STM32G4_Y.iq_fb;
  ct = (0.0085F * FOC_Controller_STM32G4_Y.id_fb + 0.175F) *
    FOC_Controller_STM32G4_B.RT_we + (8.5F * st +
    FOC_Controller_STM32G4_DW.int_q);
  umag = sqrtf(i_beta * i_beta + ct * ct);
  if (umag > 179.555893F) {
    umag = 179.555893F / umag;
    i_beta *= umag;
    ct *= umag;
  }

  FOC_Controller_STM32G4_DW.int_d += 0.2875F * i_alpha;
  FOC_Controller_STM32G4_DW.int_q += 0.2875F * st;
  if (FOC_Controller_STM32G4_DW.int_d > 179.555893F) {
    FOC_Controller_STM32G4_DW.int_d = 179.555893F;
  } else if (FOC_Controller_STM32G4_DW.int_d < -179.555893F) {
    FOC_Controller_STM32G4_DW.int_d = -179.555893F;
  }

  if (FOC_Controller_STM32G4_DW.int_q > 179.555893F) {
    FOC_Controller_STM32G4_DW.int_q = 179.555893F;
  } else if (FOC_Controller_STM32G4_DW.int_q < -179.555893F) {
    FOC_Controller_STM32G4_DW.int_q = -179.555893F;
  }

  i_alpha = 0.000149999993F * FOC_Controller_STM32G4_B.RT_we +
    FOC_Controller_STM32G4_U.theta_e_rad;
  umag = cosf(i_alpha);
  sc_a = sinf(i_alpha);
  st = FOC_Controller_STM32G4_DW.ua_z1;
  i_alpha = FOC_Controller_STM32G4_DW.ub_z1;
  FOC_Controller_STM32G4_DW.ua_z1 = umag * i_beta - sc_a * ct;
  FOC_Controller_STM32G4_DW.ub_z1 = sc_a * i_beta + umag * ct;
  i_beta = FOC_Controller_STM32G4_U.ia_adc / 0.05F;
  if (i_beta > 1.0F) {
    i_beta = 1.0F;
  } else if (i_beta < -1.0F) {
    i_beta = -1.0F;
  }

  ct = FOC_Controller_STM32G4_U.ib_adc / 0.05F;
  if (ct > 1.0F) {
    ct = 1.0F;
  } else if (ct < -1.0F) {
    ct = -1.0F;
  }

  umag = FOC_Controller_STM32G4_U.ic_adc / 0.05F;
  if (umag > 1.0F) {
    umag = 1.0F;
  } else if (umag < -1.0F) {
    umag = -1.0F;
  }

  ct *= 9.33F;
  umag *= 9.33F;

  /* Outport: '<Root>/u_alpha_cmd' incorporates:
   *  MATLAB Function: '<Root>/FOC_10kHz_FastISR'
   */
  FOC_Controller_STM32G4_Y.u_alpha_cmd = ((9.33F * i_beta - 0.5F * ct) - 0.5F *
    umag) * 0.666666687F + st;

  /* Outport: '<Root>/u_beta_cmd' incorporates:
   *  MATLAB Function: '<Root>/FOC_10kHz_FastISR'
   */
  FOC_Controller_STM32G4_Y.u_beta_cmd = (ct - umag) * 0.577350318F + i_alpha;
  if (tmp) {
    /* Chart: '<Root>/FOC_Safety_Supervisor' incorporates:
     *  Inport: '<Root>/cmd_run'
     */
    if (FOC_Controller_STM32G4_DW.is_active_c3_FOC_Controller_STM == 0) {
      FOC_Controller_STM32G4_DW.is_active_c3_FOC_Controller_STM = 1U;
      FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
        FOC_Controller_STM32G4_IN_INIT;

      /* Outport: '<Root>/state_id' */
      FOC_Controller_STM32G4_Y.state_id = 0.0F;

      /* Outport: '<Root>/pwm_en' */
      FOC_Controller_STM32G4_Y.pwm_en = 0.0F;
      rtb_run_en = 0;
      rtb_align_id_ref = 0;
      FOC_Controller_STM32G4_B.fault_code = 0.0F;
      FOC_Controller_STM32G4_DW.cnt = 0;
    } else {
      guard1 = false;
      guard2 = false;
      guard3 = false;
      switch (FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4) {
       case FOC_Controller_STM_IN_ADC_CALIB:
        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 1.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 0.0F;
        rtb_run_en = 0;
        rtb_align_id_ref = 0;
        if (FOC_Controller_STM32G4_DW.cnt >= 15) {
          FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
            FOC_Controller_S_IN_ROTOR_ALIGN;

          /* Outport: '<Root>/state_id' */
          FOC_Controller_STM32G4_Y.state_id = 2.0F;

          /* Outport: '<Root>/pwm_en' */
          FOC_Controller_STM32G4_Y.pwm_en = 1.0F;
          rtb_align_id_ref = 3;
          FOC_Controller_STM32G4_DW.cnt = 0;
        } else if (FOC_Controller_STM32G4_U.hw_trip > 0.5F) {
          FOC_Controller_STM32G4_B.fault_code = 1.0F;
          guard2 = true;
        } else if (FOC_Controller_STM32G4_U.Udc_meas > 380.0F) {
          FOC_Controller_STM32G4_B.fault_code = 2.0F;
          guard2 = true;
        } else if (FOC_Controller_STM32G4_U.Udc_meas < 200.0F) {
          FOC_Controller_STM32G4_B.fault_code = 3.0F;
          guard2 = true;
        } else if (fabsf(FOC_Controller_STM32G4_U.n_fb_rpm) > 2600.0F) {
          FOC_Controller_STM32G4_B.fault_code = 4.0F;
          guard2 = true;
        } else {
          FOC_Controller_STM32G4_DW.cnt++;
        }
        break;

       case FOC_Controller_ST_IN_FAULT_SAFE:
        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 4.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 0.0F;
        rtb_run_en = 0;
        rtb_align_id_ref = 0;
        break;

       case FOC_Controller_STM32G4_IN_INIT:
        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 0.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 0.0F;
        rtb_run_en = 0;
        rtb_align_id_ref = 0;
        if ((FOC_Controller_STM32G4_DW.cnt >= 5) &&
            (FOC_Controller_STM32G4_U.cmd_run > 0.5F)) {
          FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
            FOC_Controller_STM_IN_ADC_CALIB;

          /* Outport: '<Root>/state_id' */
          FOC_Controller_STM32G4_Y.state_id = 1.0F;
          FOC_Controller_STM32G4_DW.cnt = 0;
        } else if (FOC_Controller_STM32G4_DW.cnt <= 2147483646) {
          FOC_Controller_STM32G4_DW.cnt++;
        }
        break;

       case FOC_Controller_S_IN_ROTOR_ALIGN:
        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 2.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 1.0F;
        rtb_run_en = 0;
        rtb_align_id_ref = 3;
        if (FOC_Controller_STM32G4_DW.cnt >= 25) {
          FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
            FOC_Controller_STM32G4_IN_RUN;

          /* Outport: '<Root>/state_id' */
          FOC_Controller_STM32G4_Y.state_id = 3.0F;
          rtb_run_en = 1;
          rtb_align_id_ref = 0;
        } else if (FOC_Controller_STM32G4_U.hw_trip > 0.5F) {
          FOC_Controller_STM32G4_B.fault_code = 1.0F;
          guard3 = true;
        } else if (FOC_Controller_STM32G4_U.Udc_meas > 380.0F) {
          FOC_Controller_STM32G4_B.fault_code = 2.0F;
          guard3 = true;
        } else if (FOC_Controller_STM32G4_U.Udc_meas < 200.0F) {
          FOC_Controller_STM32G4_B.fault_code = 3.0F;
          guard3 = true;
        } else if (fabsf(FOC_Controller_STM32G4_U.n_fb_rpm) > 2600.0F) {
          FOC_Controller_STM32G4_B.fault_code = 4.0F;
          guard3 = true;
        } else {
          FOC_Controller_STM32G4_DW.cnt++;
        }
        break;

       default:
        /* Outport: '<Root>/state_id' */
        /* case IN_RUN: */
        FOC_Controller_STM32G4_Y.state_id = 3.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 1.0F;
        rtb_run_en = 1;
        rtb_align_id_ref = 0;
        if (FOC_Controller_STM32G4_U.hw_trip > 0.5F) {
          FOC_Controller_STM32G4_B.fault_code = 1.0F;
          guard1 = true;
        } else if (FOC_Controller_STM32G4_U.Udc_meas > 380.0F) {
          FOC_Controller_STM32G4_B.fault_code = 2.0F;
          guard1 = true;
        } else if (FOC_Controller_STM32G4_U.Udc_meas < 200.0F) {
          FOC_Controller_STM32G4_B.fault_code = 3.0F;
          guard1 = true;
        } else if (fabsf(FOC_Controller_STM32G4_U.n_fb_rpm) > 2600.0F) {
          FOC_Controller_STM32G4_B.fault_code = 4.0F;
          guard1 = true;
        }
        break;
      }

      if (guard3) {
        FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
          FOC_Controller_ST_IN_FAULT_SAFE;

        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 4.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 0.0F;
        rtb_align_id_ref = 0;
      }

      if (guard2) {
        FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
          FOC_Controller_ST_IN_FAULT_SAFE;

        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 4.0F;
      }

      if (guard1) {
        FOC_Controller_STM32G4_DW.is_c3_FOC_Controller_STM32G4 =
          FOC_Controller_ST_IN_FAULT_SAFE;

        /* Outport: '<Root>/state_id' */
        FOC_Controller_STM32G4_Y.state_id = 4.0F;

        /* Outport: '<Root>/pwm_en' */
        FOC_Controller_STM32G4_Y.pwm_en = 0.0F;
        rtb_run_en = 0;
      }
    }

    /* End of Chart: '<Root>/FOC_Safety_Supervisor' */

    /* Outport: '<Root>/fault_code' */
    FOC_Controller_STM32G4_Y.fault_code = FOC_Controller_STM32G4_B.fault_code;

    /* Gain: '<S3>/G_rad' incorporates:
     *  Inport: '<Root>/n_fb_rpm'
     *  Inport: '<Root>/n_ref_rpm'
     *  Sum: '<S3>/Sum_e'
     */
    i_alpha = (FOC_Controller_STM32G4_U.n_ref_rpm -
               FOC_Controller_STM32G4_U.n_fb_rpm) * 0.104719758F;

    /* Sum: '<S3>/Sum_pi' incorporates:
     *  DiscreteIntegrator: '<S3>/Int_spd'
     *  Gain: '<S3>/G_Kp'
     */
    i_beta = 0.190476194F * i_alpha + FOC_Controller_STM32G4_DW.Int_spd_DSTATE;

    /* Saturate: '<S3>/Sat_I' */
    if (i_beta > 15.0F) {
      ct = 15.0F;
    } else if (i_beta < -15.0F) {
      ct = -15.0F;
    } else {
      ct = i_beta;
    }

    /* End of Saturate: '<S3>/Sat_I' */

    /* Update for RateTransition: '<Root>/RT_id' */
    FOC_Controller_STM32G4_DW.RT_id_Buffer0 = (real32_T)rtb_align_id_ref;

    /* Update for RateTransition: '<Root>/RT_iq' incorporates:
     *  Product: '<Root>/Gate_iq'
     */
    FOC_Controller_STM32G4_DW.RT_iq_Buffer0 = ct * (real32_T)rtb_run_en;

    /* Update for RateTransition: '<Root>/RT_we' incorporates:
     *  Gain: '<Root>/G_we'
     *  Inport: '<Root>/n_fb_rpm'
     */
    FOC_Controller_STM32G4_DW.RT_we_Buffer0 = 0.418879032F *
      FOC_Controller_STM32G4_U.n_fb_rpm;

    /* Update for DiscreteIntegrator: '<S3>/Int_spd' incorporates:
     *  Gain: '<S3>/G_Kb'
     *  Gain: '<S3>/G_Ki'
     *  Sum: '<S3>/Sum_aw'
     *  Sum: '<S3>/Sum_sat'
     */
    FOC_Controller_STM32G4_DW.Int_spd_DSTATE += (ct - i_beta) * 0.04F +
      0.00761904754F * i_alpha;
  }

  rate_scheduler();
}

/* Model initialize function */
void FOC_Controller_STM32G4_initialize(void)
{
  /* (no initialization code required) */
}

/* Model terminate function */
void FOC_Controller_STM32G4_terminate(void)
{
  /* (no terminate code required) */
}

/*
 * File trailer for generated code.
 *
 * [EOF]
 */
