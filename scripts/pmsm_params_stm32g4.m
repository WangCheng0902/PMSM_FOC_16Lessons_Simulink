%% E1: STM32G4 工程化离散 FOC 参数脚本 (基于 L15 连续域基准参数扩展)
% 目标平台: STM32G4 (Cortex-M4F 硬件 float32/single, TIM 中心对齐 PWM, 12 位 SAR ADC)
% 兼容范围: 无硬件纯 Simulink 双域仿真 (控制器 discrete single / 被控对象 continuous double)

%% 1. 加载 L01-L16 统一物理与连续域基准参数
run(fullfile(fileparts(mfilename('fullpath')), 'pmsm_params.m'));

%% 2. STM32G4 双速任务调度参数
f_sw   = 10e3;              % PWM 载波与电流环频率 [Hz]
Ts_cur = 1 / f_sw;          % 电流环采样/控制周期 [s] = 100 us
N_spd  = 10;                % 转速环分频比 (10 kHz / 10 = 1 kHz)
Ts_spd = N_spd * Ts_cur;    % 转速环控制周期 [s] = 1 ms

%% 3. 数字延迟补偿开关与参数 (1.5 Ts = 1.0 Ts 计算装载 + 0.5 Ts ZOH)
k_delay_comp  = single(1.0); % 1.0 = 开启 1.5*Ts 超前角补偿; 0.0 = 关闭 (对比实验用)
delay_samples = single(1.5); % 等效延迟拍数 (单更新 1.5 拍; 峰谷双更新可改 0.75)

%% 4. 圆形电压矢量限幅开关 (1 = 圆形内切圆限幅; 0 = L15 正方形单轴限幅)
use_circle_lim = single(1.0);

%% 5. 离散化 PI 增益 (float32 / single, 后向欧拉 Backward Euler)
% 比例增益 Kp 与采样周期无关; 积分增益 Ki_d = Ki * Ts
Kp_id_g4  = single(Kp_id);                % 8.5000 V/A
Ki_id_g4  = single(Ki_id * Ts_cur);       % 0.2875 V/(A*tick) @ 10 kHz
Kp_iq_g4  = single(Kp_iq);                % 8.5000 V/A
Ki_iq_g4  = single(Ki_iq * Ts_cur);       % 0.2875 V/(A*tick) @ 10 kHz

Kp_spd_g4 = single(Kp_spd);               % 0.1905 A/(rad/s)
Ki_spd_g4 = single(Ki_spd * Ts_spd);      % 0.007619 A/(rad/s*tick) @ 1 kHz
Kb_spd_g4 = single(Kb_spd * Ts_spd);      % 0.0400 @ 1 kHz (抗饱和反计算增益)

%% 6. 控制器侧 single 物理常数 (避免混入 double 拖慢 Cortex-M4F FPU)
Ld_g4    = single(Ld);
Lq_g4    = single(Lq);
psi_f_g4 = single(psi_f);
U_max_g4 = single(U_max);                 % 179.556 V (311 / sqrt(3))
I_max_g4 = single(I_max);                 % 15.0 A
Ts_cur_f = single(Ts_cur);
rpm2rads_g4 = single(pi / 30);

fprintf(['STM32G4 离散参数已加载: f_sw=%.0f kHz, Ts_cur=%.0f us, Ts_spd=%.1f ms, ', ...
    'Ki_id_d=%.4f, Ki_spd_d=%.6f, Kb_d=%.4f (k_delay_comp=%d, circle_lim=%d)\n'], ...
    f_sw/1e3, Ts_cur*1e6, Ts_spd*1e3, double(Ki_id_g4), double(Ki_spd_g4), double(Kb_spd_g4), ...
    int32(k_delay_comp), int32(use_circle_lim));
