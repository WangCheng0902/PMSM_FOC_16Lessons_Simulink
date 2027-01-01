/*
 * FOC_Controller_STM32G4_sil_sfun.c
 * Simulink Level-2 C MEX S-Function SIL Wrapper
 * Directly compiles and executes Embedded Coder generated FOC_Controller_STM32G4.c
 * inside the closed-loop L20 PMSM + ADC + Deadtime + Encoder + TIM Break plant.
 */
#define S_FUNCTION_NAME  FOC_Controller_STM32G4_sil_sfun
#define S_FUNCTION_LEVEL 2

#include "simstruc.h"
#define FOC_Controller_STM32G4_COMMON_INCLUDES_
#include "FOC_Controller_STM32G4.h"

static void mdlInitializeSizes(SimStruct *S)
{
    int_T i;
    ssSetNumSFcnParams(S, 0);
    if (ssGetNumSFcnParams(S) != ssGetSFcnParamsCount(S)) {
        return;
    }

    if (!ssSetNumInputPorts(S, 9)) return;
    for (i = 0; i < 9; i++) {
        ssSetInputPortWidth(S, i, 1);
        ssSetInputPortDataType(S, i, SS_SINGLE);
        ssSetInputPortRequiredContiguous(S, i, 1);
        ssSetInputPortDirectFeedThrough(S, i, 1);
    }

    if (!ssSetNumOutputPorts(S, 7)) return;
    for (i = 0; i < 7; i++) {
        ssSetOutputPortWidth(S, i, 1);
        ssSetOutputPortDataType(S, i, SS_SINGLE);
    }

    ssSetNumSampleTimes(S, 1);
    ssSetOptions(S, SS_OPTION_EXCEPTION_FREE_CODE);
}

static void mdlInitializeSampleTimes(SimStruct *S)
{
    ssSetSampleTime(S, 0, 1.0e-4); /* 10 kHz base rate (Ts_cur) */
    ssSetOffsetTime(S, 0, 0.0);
}

#define MDL_START
static void mdlStart(SimStruct *S)
{
    (void)S;
    FOC_Controller_STM32G4_initialize();
}

static void mdlOutputs(SimStruct *S, int_T tid)
{
    (void)tid;
    /* Read 9 single inputs from Simulink into Embedded Coder rtU struct */
    FOC_Controller_STM32G4_U.n_ref_rpm   = *((const real32_T *)ssGetInputPortSignal(S, 0));
    FOC_Controller_STM32G4_U.n_fb_rpm    = *((const real32_T *)ssGetInputPortSignal(S, 1));
    FOC_Controller_STM32G4_U.Udc_meas    = *((const real32_T *)ssGetInputPortSignal(S, 2));
    FOC_Controller_STM32G4_U.hw_trip     = *((const real32_T *)ssGetInputPortSignal(S, 3));
    FOC_Controller_STM32G4_U.cmd_run     = *((const real32_T *)ssGetInputPortSignal(S, 4));
    FOC_Controller_STM32G4_U.ia_adc      = *((const real32_T *)ssGetInputPortSignal(S, 5));
    FOC_Controller_STM32G4_U.ib_adc      = *((const real32_T *)ssGetInputPortSignal(S, 6));
    FOC_Controller_STM32G4_U.ic_adc      = *((const real32_T *)ssGetInputPortSignal(S, 7));
    FOC_Controller_STM32G4_U.theta_e_rad = *((const real32_T *)ssGetInputPortSignal(S, 8));

    /* Execute Embedded Coder generated STM32G4 step() (10 kHz fast + 1 kHz scheduler) */
    FOC_Controller_STM32G4_step();

    /* Write 7 single outputs from Embedded Coder rtY struct back to Simulink */
    *((real32_T *)ssGetOutputPortSignal(S, 0)) = FOC_Controller_STM32G4_Y.u_alpha_cmd;
    *((real32_T *)ssGetOutputPortSignal(S, 1)) = FOC_Controller_STM32G4_Y.u_beta_cmd;
    *((real32_T *)ssGetOutputPortSignal(S, 2)) = FOC_Controller_STM32G4_Y.pwm_en;
    *((real32_T *)ssGetOutputPortSignal(S, 3)) = FOC_Controller_STM32G4_Y.state_id;
    *((real32_T *)ssGetOutputPortSignal(S, 4)) = FOC_Controller_STM32G4_Y.fault_code;
    *((real32_T *)ssGetOutputPortSignal(S, 5)) = FOC_Controller_STM32G4_Y.id_fb;
    *((real32_T *)ssGetOutputPortSignal(S, 6)) = FOC_Controller_STM32G4_Y.iq_fb;
}

static void mdlTerminate(SimStruct *S)
{
    (void)S;
    FOC_Controller_STM32G4_terminate();
}

#ifdef MATLAB_MEX_FILE
#include "simulink.c"
#else
#include "cg_sfun.h"
#endif
