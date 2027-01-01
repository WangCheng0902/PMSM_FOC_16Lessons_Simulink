%% E3: STM32G4 Stateflow 上电状态机与硬件 Break 保护参数脚本 (基于 E2 L18 扩展)
% 优化 E2 最佳参数: I_dt_comp_band = 0.05 A (THD 2.6%), fc_spd_lpf = 150 Hz (高相位裕度)
% 新增 Stateflow 监控状态机 (1 kHz) + 模拟 STM32G4 TIM Break 硬件过流封波 (<100 us)

run(fullfile(fileparts(mfilename('fullpath')), 'pmsm_params_e2_hw.m'));

%% 1. 采用 E2 专题实验验证后的最佳硬件补偿参数
I_dt_comp_band = single(0.05);    % 黄金斜坡带 (200 rpm THD = 2.60%)
fc_spd_lpf     = 150;             % 测速 LPF 150 Hz (~4.7x 转速环带宽, 相位滞后 < 12 deg)
alpha_spd_lpf  = single(1 - exp(-2 * pi * fc_spd_lpf * Ts_spd));

%% 2. 上电校准状态机时序参数 (运行于 1 kHz 慢中断, 单位: ticks = ms)
ticks_init   = int32(5);          % INIT 自检: 0 ~ 5 ms
ticks_calib  = int32(15);         % ADC_CALIB 零漂校准: 5 ~ 20 ms
ticks_align  = int32(25);         % ROTOR_ALIGN 直流吸合预定位: 20 ~ 45 ms
I_align_ref  = single(3.0);       % 预定位直轴电流指令 [A]

%% 3. 故障保护阈值 (STM32G4 软件慢保护 + TIM Break 硬件快保护)
I_oc_hw      = 18.0;              % 硬件模拟比较器过流封波阈值 [A] (高于 15 A 限流 20%)
Udc_ov_lim   = single(380.0);     % 母线过压保护阈值 [V]
Udc_uv_lim   = single(200.0);     % 母线欠压保护阈值 [V]
n_os_lim     = single(2600.0);    % 超速保护阈值 [rpm]

%% 4. 故障注入测试开关 (默认 0 = 正常工况)
fault_ov_time = 10.0;             % 母线过压故障注入时刻 [s] (10 s 表示不注入)
fault_ov_val  = 410.0;            % 注入过压值 [V]
fault_oc_time = 10.0;             % 硬件过流故障注入时刻 [s] (模拟桥臂直通/相间短路尖峰)
fault_oc_amp  = 25.0;             % 注入过流尖峰幅值 [A]

fprintf(['E3 Stateflow 保护参数已加载: INIT=%dms -> CALIB=%dms -> ALIGN=%dms (id=%.1fA) -> RUN | ', ...
    '保护阈值: HW_OC=%.1fA, OV=%.0fV, UV=%.0fV, OS=%.0frpm\n'], ...
    ticks_init, ticks_calib, ticks_align, double(I_align_ref), ...
    I_oc_hw, double(Udc_ov_lim), double(Udc_uv_lim), double(n_os_lim));
