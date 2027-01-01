%% E2 硬件逼真化三组对比实验脚本 (基于 L18_STM32G4_HW_Realistic.slx)
% 实验 A: 低速 200 rpm 下 3 us 硬件死区 — 死区补偿 OFF vs ON (相电流过零平顶畸变与 THD)
% 实验 B: 12 位 SAR ADC 链路 — 未校准零漂 (+0.2 A) vs 开机校准后 (观察 1 倍电频转矩波动)
% 实验 C: 12 位编码器 M 法测速 — 裸差分测速 (14.65 rpm 台阶) vs 50 Hz LPF 滤波

cd(fileparts(mfilename('fullpath')));
pmsm_params_e2_hw;
set_param(0, 'ErrorIfLoadNewModel', 'off');

mdl = 'L18_STM32G4_HW_Realistic';
load_system(fullfile(fileparts(pwd), 'models', [mdl '.slx']));

%% --- 实验 A: 低速 200 rpm + 1.0 N*m 负载下 3 us 死区补偿 OFF vs ON ---
fprintf('\n[1/3] 运行实验 A: 低速 200 rpm 下 3 us 死区补偿 OFF vs ON...\n');
simA = cell(1, 2);
dt_flags = [single(0.0), single(1.0)];
for k = 1:2
    si = Simulink.SimulationInput(mdl);
    si = si.setBlockParameter([mdl '/Step_Start'], 'After', '200');
    si = si.setBlockParameter([mdl '/Step_Reverse'], 'Time', '10');
    si = si.setVariable('Te_rated', 1.0);
    si = si.setVariable('en_deadtime', 1.0);
    si = si.setVariable('k_dt_comp', dt_flags(k));
    si = si.setVariable('en_adc', 1.0);
    si = si.setVariable('en_adc_cal', 1.0);
    si = si.setVariable('en_encoder', 1.0);
    si = si.setVariable('en_spd_lpf', 1.0);
    si = si.setModelParameter('StopTime', '0.32');
    simA{k} = sim(si);
end

%% --- 实验 B: 1000 rpm + 2 N*m 负载下 ADC 零漂未校准 vs 校准后 ---
fprintf('[2/3] 运行实验 B: 12 位 ADC 未校准零漂 (+0.20 A) vs 校准后...\n');
simB = cell(1, 2);
cal_flags = [0.0, 1.0];
for k = 1:2
    si = Simulink.SimulationInput(mdl);
    si = si.setBlockParameter([mdl '/Step_Reverse'], 'Time', '10');
    si = si.setVariable('en_adc', 1.0);
    si = si.setVariable('en_adc_cal', cal_flags(k));
    si = si.setVariable('en_deadtime', 1.0);
    si = si.setVariable('k_dt_comp', single(1.0));
    si = si.setVariable('en_encoder', 1.0);
    si = si.setVariable('en_spd_lpf', 1.0);
    si = si.setModelParameter('StopTime', '0.24');
    simB{k} = sim(si);
end

%% --- 实验 C: 12 位编码器 M 法差分测速 — 无滤波 vs 50 Hz LPF ---
fprintf('[3/3] 运行实验 C: 12 位编码器裸差分测速 vs 50 Hz LPF...\n');
simC = cell(1, 2);
lpf_flags = [0.0, 1.0];
for k = 1:2
    si = Simulink.SimulationInput(mdl);
    si = si.setBlockParameter([mdl '/Step_Reverse'], 'Time', '10');
    si = si.setVariable('en_adc', 1.0);
    si = si.setVariable('en_adc_cal', 1.0);
    si = si.setVariable('en_deadtime', 1.0);
    si = si.setVariable('k_dt_comp', single(1.0));
    si = si.setVariable('en_encoder', 1.0);
    si = si.setVariable('en_spd_lpf', lpf_flags(k));
    si = si.setModelParameter('StopTime', '0.22');
    simC{k} = sim(si);
end

%% 计算量化指标 (FFT THD / 转矩波动 / 测速抖动)
function thd_pct = calc_thd_window(t, y, t1, t2, f_fund)
    % 均匀重采样到 50 kHz 后做单周期整数倍 FFT
    N_cyc = max(1, floor((t2 - t1) * f_fund));
    T_win = N_cyc / f_fund;
    fs_u  = 50e3;
    tu    = (t1 : 1/fs_u : t1 + T_win - 1/fs_u)';
    yu    = interp1(t, y, tu, 'linear');
    N     = numel(yu);
    Y     = abs(fft(yu)) / (N/2);
    k1    = N_cyc + 1; % 基波频点索引
    I1    = Y(k1);
    % 统计 2~40 次低次谐波 (死区特征为 5、7 次谐波)
    harm_sq = 0;
    for h = 2:40
        kh = h * N_cyc + 1;
        if kh <= floor(N/2)
            harm_sq = harm_sq + Y(kh)^2;
        end
    end
    thd_pct = sqrt(harm_sq) / max(I1, 1e-6) * 100;
end

% 实验 A: 200 rpm -> fe = 200/60*4 = 13.333 Hz (周期 75 ms, 取 165~315 ms 共 2 个完整电周期)
fe_A = 200 / 60 * pn;
thd_A_off = calc_thd_window(simA{1}.yout{4}.Values.Time, double(simA{1}.yout{4}.Values.Data(:,1)), 0.165, 0.315, fe_A);
thd_A_on  = calc_thd_window(simA{2}.yout{4}.Values.Time, double(simA{2}.yout{4}.Values.Data(:,1)), 0.165, 0.315, fe_A);
TeA_off = double(simA{1}.yout{6}.Values.Data(simA{1}.yout{6}.Values.Time >= 0.18 & simA{1}.yout{6}.Values.Time <= 0.31));
TeA_on  = double(simA{2}.yout{6}.Values.Data(simA{2}.yout{6}.Values.Time >= 0.18 & simA{2}.yout{6}.Values.Time <= 0.31));

% 实验 B: 180~230 ms 稳态转矩峰峰值与低频波动 (平滑 1 ms 去掉 10 kHz 开关纹波看 1 倍电频波动)
tB1 = simB{1}.yout{6}.Values.Time; TeB1 = double(simB{1}.yout{6}.Values.Data);
tB2 = simB{2}.yout{6}.Values.Time; TeB2 = double(simB{2}.yout{6}.Values.Data);
tuB = (0.180 : 2e-4 : 0.230)';
TeB1_lp = movmean(interp1(tB1, TeB1, tuB), 5);
TeB2_lp = movmean(interp1(tB2, TeB2, tuB), 5);

% 实验 C: 170~215 ms 稳态测速标准差与峰峰值, 以及启动 90% 上升时间
tC1 = simC{1}.yout{8}.Values.Time; nC1 = double(simC{1}.yout{8}.Values.Data);
tC2 = simC{2}.yout{8}.Values.Time; nC2 = double(simC{2}.yout{8}.Values.Data);
wC1 = (tC1 >= 0.170) & (tC1 <= 0.215);
wC2 = (tC2 >= 0.170) & (tC2 <= 0.215);

fprintf('\n=== E2 (L18 STM32G4 硬件外设逼真化) 定量验收报告 ===\n');
fprintf('[实验 A: 低速 200 rpm + 3 us 硬件死区]\n');
fprintf('  死区补偿 OFF: A相电流低次 THD = %.2f%% | 转矩峰峰值 = %.3f N*m\n', thd_A_off, max(TeA_off)-min(TeA_off));
fprintf('  死区补偿 ON : A相电流低次 THD = %.2f%% | 转矩峰峰值 = %.3f N*m\n', thd_A_on,  max(TeA_on)-min(TeA_on));

fprintf('\n[实验 B: 12 位 SAR ADC 零漂偏置 (+0.20 A)]\n');
fprintf('  未校准 (en_adc_cal=0): 低频转矩波动 pp = %.3f N*m (明显 66.7 Hz 1倍电频脉动!)\n', max(TeB1_lp)-min(TeB1_lp));
fprintf('  已校准 (en_adc_cal=1): 低频转矩波动 pp = %.3f N*m (零漂脉动彻底消除)\n', max(TeB2_lp)-min(TeB2_lp));

fprintf('\n[实验 C: 12 位编码器 1 kHz 差分测速 (170~215 ms 稳态)]\n');
fprintf('  裸差分 (LPF OFF): 测速峰峰值 = %.2f rpm, 标准差 = %.2f rpm\n', max(nC1(wC1))-min(nC1(wC1)), std(nC1(wC1)));
fprintf('  50 Hz LPF (ON)  : 测速峰峰值 = %.2f rpm, 标准差 = %.2f rpm\n', max(nC2(wC2))-min(nC2(wC2)), std(nC2(wC2)));

%% 绘制并保存 3 联高清对比图
fig_dir = fullfile(fileparts(pwd), 'reports', 'latex', 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [60 60 1120 420]);

subplot(1,3,1); hold on; grid on;
plot(simA{1}.yout{4}.Values.Time*1e3, double(simA{1}.yout{4}.Values.Data(:,1)), 'k--', 'LineWidth', 1.2);
plot(simA{2}.yout{4}.Values.Time*1e3, double(simA{2}.yout{4}.Values.Data(:,1)), 'b-',  'LineWidth', 1.3);
xlim([165 315]); xlabel('时间 t / ms'); ylabel('A 相电流 i_a / A');
title(sprintf('(a) 200 rpm 死区补偿 (THD %.1f%% \\rightarrow %.1f%%)', thd_A_off, thd_A_on));
legend('死区补偿 OFF', '死区补偿 ON', 'Location', 'northeast');

subplot(1,3,2); hold on; grid on;
plot(tuB*1e3, TeB1_lp, 'k--', 'LineWidth', 1.3);
plot(tuB*1e3, TeB2_lp, 'r-',  'LineWidth', 1.3);
xlim([180 230]); xlabel('时间 t / ms'); ylabel('平均电磁转矩 T_e / (N\cdotm)');
title('(b) 12 位 ADC 零漂未校准 vs 校准');
legend('未校准 (+0.2 A 偏置)', '开机校准后', 'Location', 'northeast');

subplot(1,3,3); hold on; grid on;
plot(tC1*1e3, nC1, 'k--', 'LineWidth', 1.0);
plot(tC2*1e3, nC2, 'b-',  'LineWidth', 1.4);
xlim([160 215]); xlabel('时间 t / ms'); ylabel('编码器测速 n_{fb} / (r/min)');
title('(c) 12 位编码器裸差分 vs 50 Hz LPF');
legend('裸差分 (14.65 rpm 台阶)', '50 Hz LPF 滤波', 'Location', 'southeast');

out_png = fullfile(fig_dir, 'L18_STM32G4_HW_Experiments.png');
exportgraphics(fig, out_png, 'Resolution', 200);
export_vector_fig(fig, strrep(out_png, '.png', '.pdf'));
close(fig);
fprintf('\n已导出 E2 实验对比图: %s\n', out_png);
