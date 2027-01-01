%% E2: STM32G4 硬件外设逼真化参数脚本 (基于 E1 L17 扩展)
% 新增 3 大硬件非理想模块与独立开关:
%   1) 12 位 SAR ADC 电流采样链路 (±20 A, 9.77 mA/LSB, 噪声, 零漂偏置与校准)
%   2) 3 us 硬件死区电压损失 (9.33 V) + 低速极性斜坡死区补偿
%   3) 12 位编码器量化 (4096 线) + 1 kHz M 法差分测速 (14.65 rpm/LSB) + 50 Hz LPF

run(fullfile(fileparts(mfilename('fullpath')), 'pmsm_params_stm32g4.m'));

%% 1. 12 位 SAR ADC 电流采样链路参数
en_adc         = 1.0;             % 1 = 启用 12 位 ADC 量化+噪声+零漂; 0 = 理想采样
adc_full_scale = 20.0;            % 硬件满量程 ±20 A (留 1.33 倍余量)
adc_bits       = 12;              % STM32G4 12 位 SAR ADC
adc_lsb_A      = (2 * adc_full_scale) / (2^adc_bits); % 9.7656 mA/LSB
adc_noise_amp  = 0.035;           % 等效峰值采样噪声 [A] (~±3.5 LSB, 均匀/白噪)
adc_off_a      = 0.20;            % A 相运放未校准零漂偏置 [A] (实验 B 放大演示)
adc_off_b      = -0.10;           % B 相零漂偏置 [A]
adc_off_c      = -0.10;           % C 相零漂偏置 [A]
en_adc_cal     = 1.0;             % 1 = 已执行开机零漂校准 (扣除 Offset); 0 = 未校准

%% 2. 3 us 硬件死区与低速死区补偿参数
en_deadtime    = 1.0;             % 1 = 逆变器计入 3 us 死区压降; 0 = 理想无死区
Td_hw          = 3e-6;            % 硬件死区时间 [s] = 3 us
V_dead         = (Td_hw / Ts_cur) * Udc; % 单相死区等效压降 = 9.33 V
I_dt_phys_band = 0.05;            % 物理续流二极管过零过渡带 [A]

k_dt_comp      = single(1.0);     % 1 = 开启软件死区补偿; 0 = 关闭死区补偿
V_dead_g4      = single(V_dead);  % single(9.33 V)
I_dt_comp_band = single(0.15);    % 软件补偿过零斜坡带 [A] (防 ADC 噪声抖振)

%% 3. 12 位编码器量化 + 1 kHz M 法测速 + 低通滤波参数
en_encoder     = 1.0;             % 1 = 使用 12 位编码器差分测速; 0 = 理想转速反馈
enc_cpr        = 4096;            % 12 位编码器每转脉冲数 (0.088 deg/LSB)
enc_q_rad      = 2 * pi / enc_cpr;% 机械角量化步长 [rad]
en_spd_lpf     = 1.0;             % 1 = 启用 50 Hz 一阶低通滤波; 0 = 裸差分测速
fc_spd_lpf     = 50;              % 测速低通截止频率 [Hz] (时间常数 ~3.2 ms)
alpha_spd_lpf  = single(1 - exp(-2 * pi * fc_spd_lpf * Ts_spd)); % ~0.2696 @ 1 kHz

fprintf(['E2 硬件参数已加载: ADC 12-bit (%.2f mA/LSB, en=%d, cal=%d) | ', ...
    '死区 Td=%.0f us (V_dead=%.2f V, en=%d, comp=%d) | 编码器 %d CPR (en=%d, LPF=%d, alpha=%.3f)\n'], ...
    adc_lsb_A*1e3, int32(en_adc), int32(en_adc_cal), Td_hw*1e6, V_dead, int32(en_deadtime), ...
    int32(k_dt_comp), enc_cpr, int32(en_encoder), int32(en_spd_lpf), double(alpha_spd_lpf));
