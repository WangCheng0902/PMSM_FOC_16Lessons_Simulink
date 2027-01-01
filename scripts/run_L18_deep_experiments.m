%% E2 深度工程专题三组小实验 (基于 L18_STM32G4_HW_Realistic.slx)
% 专题 1: 200 rpm 死区补偿过零斜坡带宽度 I_dt_comp_band 对比 (OFF vs 0.15 A vs 0.05 A vs 0.01 A)
% 专题 2: ADC 零漂三相对称 (+0.2/+0.2/+0.2 A) vs 不对称 (+0.2/-0.1/-0.1 A) vs 已校准
% 专题 3: 编码器测速 LPF 截止频率对比 (无滤波 vs 50 Hz vs 15 Hz vs 5 Hz 失稳边界!)

cd(fileparts(mfilename('fullpath')));
pmsm_params_e2_hw;
set_param(0, 'ErrorIfLoadNewModel', 'off');
mdl = 'L18_STM32G4_HW_Realistic';
load_system(fullfile(fileparts(pwd), 'models', [mdl '.slx']));

fig_dir = fullfile(fileparts(pwd), 'reports', 'latex', 'figures');
art_dir = 'C:\Users\WangCheng\.gemini\antigravity\brain\67a6b7f9-1f8a-45a3-bc1d-e67d539cc4ac';

function thd_pct = calc_thd_win(t, y, t1, t2, f_fund)
    N_cyc = max(1, floor((t2 - t1) * f_fund));
    T_win = N_cyc / f_fund;
    fs_u  = 50e3;
    tu    = (t1 : 1/fs_u : t1 + T_win - 1/fs_u)';
    yu    = interp1(t, y, tu, 'linear');
    N     = numel(yu);
    Y     = abs(fft(yu)) / (N/2);
    I1    = Y(N_cyc + 1);
    harm_sq = 0;
    for h = 2:40
        kh = h * N_cyc + 1;
        if kh <= floor(N/2), harm_sq = harm_sq + Y(kh)^2; end
    end
    thd_pct = sqrt(harm_sq) / max(I1, 1e-6) * 100;
end

%% =========================================================================
%  专题 1: 过零斜坡带宽度对 200 rpm 死区补偿 THD 的影响
%  =========================================================================
fprintf('\n=== [专题 1] 死区补偿过零斜坡带 I_dt_comp_band 对比 (200 rpm) ===\n');
fe_A = 200 / 60 * pn;
q1_cfgs = { ...
    struct('name','补偿 OFF',          'k_dt',single(0), 'band',single(0.15)), ...
    struct('name','斜坡带 0.15 A',     'k_dt',single(1), 'band',single(0.15)), ...
    struct('name','斜坡带 0.05 A',     'k_dt',single(1), 'band',single(0.05)), ...
    struct('name','极窄带 0.01 A',     'k_dt',single(1), 'band',single(0.01)) ...
};
simQ1 = cell(1, 4); thdQ1 = zeros(1, 4);
for k = 1:4
    si = Simulink.SimulationInput(mdl);
    si = si.setBlockParameter([mdl '/Step_Start'], 'After', '200');
    si = si.setBlockParameter([mdl '/Step_Reverse'], 'Time', '10');
    si = si.setVariable('Te_rated', 1.0);
    si = si.setVariable('en_deadtime', 1.0);
    si = si.setVariable('k_dt_comp', q1_cfgs{k}.k_dt);
    si = si.setVariable('I_dt_comp_band', q1_cfgs{k}.band);
    si = si.setVariable('en_adc', 1.0);
    si = si.setVariable('en_adc_cal', 1.0);
    si = si.setModelParameter('StopTime', '0.32');
    simQ1{k} = sim(si);
    thdQ1(k) = calc_thd_win(simQ1{k}.yout{4}.Values.Time, double(simQ1{k}.yout{4}.Values.Data(:,1)), 0.165, 0.315, fe_A);
    fprintf('  %-14s -> 低次电流 THD = %.2f%%\n', q1_cfgs{k}.name, thdQ1(k));
end

fig1 = figure('Visible', 'off', 'Color', 'w', 'Position', [80 60 1000 400]);
subplot(1,2,1); hold on; grid on;
plot(simQ1{1}.yout{4}.Values.Time*1e3, double(simQ1{1}.yout{4}.Values.Data(:,1)), 'k--', 'LineWidth', 1.1);
plot(simQ1{2}.yout{4}.Values.Time*1e3, double(simQ1{2}.yout{4}.Values.Data(:,1)), 'b-.', 'LineWidth', 1.2);
plot(simQ1{3}.yout{4}.Values.Time*1e3, double(simQ1{3}.yout{4}.Values.Data(:,1)), 'r-',  'LineWidth', 1.4);
xlim([165 245]); xlabel('时间 t / ms'); ylabel('A 相电流 i_a / A');
title('(a) 过零斜坡带越匹配物理过渡带，正弦度越好');
legend(sprintf('OFF (%.1f%%)', thdQ1(1)), sprintf('0.15 A (%.1f%%)', thdQ1(2)), sprintf('0.05 A (%.1f%%)', thdQ1(3)), 'Location', 'northeast');

subplot(1,2,2); hold on; grid on;
plot(simQ1{3}.yout{4}.Values.Time*1e3, double(simQ1{3}.yout{4}.Values.Data(:,1)), 'r-',  'LineWidth', 1.4);
plot(simQ1{4}.yout{4}.Values.Time*1e3, double(simQ1{4}.yout{4}.Values.Data(:,1)), 'k--', 'LineWidth', 1.1);
xlim([193 208]); ylim([-0.35 0.35]); xlabel('时间 t / ms'); ylabel('A 相电流 i_a / A');
title('(b) 过零局部放大: 0.05 A 平滑 vs 0.01 A 受噪抖振');
legend(sprintf('0.05 A (%.1f%%)', thdQ1(3)), sprintf('0.01 A (%.1f%%)', thdQ1(4)), 'Location', 'southeast');

exportgraphics(fig1, fullfile(fig_dir, 'L18_Q1_DeadtimeBand.png'), 'Resolution', 200);
export_vector_fig(fig1, fullfile(fig_dir, 'L18_Q1_DeadtimeBand.pdf'));
copyfile(fullfile(fig_dir, 'L18_Q1_DeadtimeBand.png'), fullfile(art_dir, 'L18_Q1_DeadtimeBand.png'), 'f');
close(fig1);

%% =========================================================================
%  专题 2: ADC 零漂三相对称 (+0.2/+0.2/+0.2 A) vs 不对称 (+0.2/-0.1/-0.1 A) vs 已校准
%  =========================================================================
fprintf('\n=== [专题 2] ADC 零漂三相对称 vs 不对称对比 (1000 rpm, 2 N*m) ===\n');
q2_cfgs = { ...
    struct('name','不对称零漂 (+0.2/-0.1/-0.1 A)', 'oa',0.20,'ob',-0.10,'oc',-0.10,'cal',0.0), ...
    struct('name','三相对称零漂 (+0.2/+0.2/+0.2 A)','oa',0.20,'ob', 0.20,'oc', 0.20,'cal',0.0), ...
    struct('name','开机校准后 (en_adc_cal=1)',      'oa',0.20,'ob',-0.10,'oc',-0.10,'cal',1.0) ...
};
simQ2 = cell(1, 3); tuB = (0.180 : 2e-4 : 0.230)'; TeQ2_lp = zeros(numel(tuB), 3);
for k = 1:3
    si = Simulink.SimulationInput(mdl);
    si = si.setBlockParameter([mdl '/Step_Reverse'], 'Time', '10');
    si = si.setVariable('en_adc', 1.0);
    si = si.setVariable('adc_off_a', q2_cfgs{k}.oa);
    si = si.setVariable('adc_off_b', q2_cfgs{k}.ob);
    si = si.setVariable('adc_off_c', q2_cfgs{k}.oc);
    si = si.setVariable('en_adc_cal', q2_cfgs{k}.cal);
    si = si.setModelParameter('StopTime', '0.24');
    simQ2{k} = sim(si);
    tB = simQ2{k}.yout{6}.Values.Time; TeB = double(simQ2{k}.yout{6}.Values.Data);
    TeQ2_lp(:,k) = movmean(interp1(tB, TeB, tuB), 5);
    fprintf('  %-32s -> 低频转矩波动 pp = %.3f N*m\n', q2_cfgs{k}.name, max(TeQ2_lp(:,k))-min(TeQ2_lp(:,k)));
end

fig2 = figure('Visible', 'off', 'Color', 'w', 'Position', [80 60 980 390]);
subplot(1,2,1); hold on; grid on;
plot(tuB*1e3, TeQ2_lp(:,1), 'k--', 'LineWidth', 1.3);
plot(tuB*1e3, TeQ2_lp(:,2), 'b-',  'LineWidth', 1.4);
plot(tuB*1e3, TeQ2_lp(:,3), 'r:',  'LineWidth', 1.4);
xlim([180 230]); xlabel('时间 t / ms'); ylabel('平均电磁转矩 T_e / (N\cdotm)');
title('(a) 三相对称共模零漂被 Clarke 矩阵天然抵消!');
legend('不对称零漂 (+0.2/-0.1/-0.1)', '三相对称零漂 (+0.2/+0.2/+0.2)', '开机校准后', 'Location', 'northeast');

subplot(1,2,2); hold on; grid on;
% FFT 频谱展示 66.7 Hz (1倍电频) 尖峰
fs_b = 5000; N_b = numel(tuB); f_ax = (0:floor(N_b/2))*fs_b/N_b;
for k = 1:2
    Y = abs(fft(TeQ2_lp(:,k) - mean(TeQ2_lp(:,k)))) / (N_b/2);
    if k==1, plot(f_ax, Y(1:numel(f_ax)), 'k--', 'LineWidth', 1.4);
    else,    plot(f_ax, Y(1:numel(f_ax)), 'b-',  'LineWidth', 1.4); end
end
xlim([0 250]); xlabel('频率 f / Hz'); ylabel('转矩脉动幅值 / (N\cdotm)');
title('(b) 转矩频谱: 不对称零漂精确激发 66.7 Hz (1 倍电频)');
legend('不对称零漂', '三相对称零漂', 'Location', 'northeast');

exportgraphics(fig2, fullfile(fig_dir, 'L18_Q2_ADCOffsetGain.png'), 'Resolution', 200);
export_vector_fig(fig2, fullfile(fig_dir, 'L18_Q2_ADCOffsetGain.pdf'));
copyfile(fullfile(fig_dir, 'L18_Q2_ADCOffsetGain.png'), fullfile(art_dir, 'L18_Q2_ADCOffsetGain.png'), 'f');
close(fig2);

%% =========================================================================
%  专题 3: 编码器测速 LPF 截止频率对比 (无滤波 vs 50 Hz vs 15 Hz vs 5 Hz)
%  =========================================================================
fprintf('\n=== [专题 3] 编码器测速 LPF 截止频率权衡 (噪声 vs 滞后失稳) ===\n');
fc_list = [0, 50, 15, 5]; % 0 表示 LPF OFF
labels3 = {'裸差分 (LPF OFF)', 'LPF 50 Hz (\tau=3.2 ms)', 'LPF 15 Hz (\tau=10.6 ms)', 'LPF 5 Hz (\tau=31.8 ms)'};
simQ3 = cell(1, 4);
for k = 1:4
    si = Simulink.SimulationInput(mdl);
    si = si.setBlockParameter([mdl '/Step_Reverse'], 'Time', '10');
    si = si.setVariable('en_encoder', 1.0);
    if fc_list(k) == 0
        si = si.setVariable('en_spd_lpf', 0.0);
    else
        si = si.setVariable('en_spd_lpf', 1.0);
        si = si.setVariable('alpha_spd_lpf', single(1 - exp(-2*pi*fc_list(k)*Ts_spd)));
    end
    si = si.setModelParameter('StopTime', '0.24');
    simQ3{k} = sim(si);
    tn = simQ3{k}.yout{2}.Values.Time*1e3; nv = double(simQ3{k}.yout{2}.Values.Data);
    pk = max(nv(tn < 120)); os = (pk - 1000)/10;
    drp = 1000 - min(nv(tn >= 120));
    te = simQ3{k}.yout{8}.Values.Time*1e3; ne = double(simQ3{k}.yout{8}.Values.Data);
    sd = std(ne(te >= 180 & te <= 235));
    fprintf('  %-24s -> 启动超调=%.2f%% | 突载跌落=%.1f rpm | 稳态测速标准差=%.2f rpm\n', labels3{k}, os, drp, sd);
end

fig3 = figure('Visible', 'off', 'Color', 'w', 'Position', [80 60 1000 400]);
styles3 = {'k:', 'b-', 'm--', 'r-'}; widths3 = [1.1, 1.4, 1.3, 1.3];

subplot(1,2,1); hold on; grid on;
for k = 1:4
    plot(simQ3{k}.yout{2}.Values.Time*1e3, double(simQ3{k}.yout{2}.Values.Data), styles3{k}, 'LineWidth', widths3(k));
end
xlim([0 240]); xlabel('时间 t / ms'); ylabel('真实转速 n / (r/min)');
title('(a) 滤波过狠 (5 Hz) 吃光相位裕度: 超调暴增且剧烈振荡!');
legend(labels3, 'Location', 'southeast');

subplot(1,2,2); hold on; grid on;
for k = 1:4
    plot(simQ3{k}.yout{8}.Values.Time*1e3, double(simQ3{k}.yout{8}.Values.Data), styles3{k}, 'LineWidth', widths3(k));
end
xlim([170 235]); xlabel('时间 t / ms'); ylabel('测速反馈 n_{fb} / (r/min)');
title('(b) 稳态测速对比: 50 Hz 兼顾平滑与稳定');
legend(labels3, 'Location', 'southwest');

exportgraphics(fig3, fullfile(fig_dir, 'L18_Q3_EncoderLPF.png'), 'Resolution', 200);
export_vector_fig(fig3, fullfile(fig_dir, 'L18_Q3_EncoderLPF.pdf'));
copyfile(fullfile(fig_dir, 'L18_Q3_EncoderLPF.png'), fullfile(art_dir, 'L18_Q3_EncoderLPF.png'), 'f');
close(fig3);
fprintf('\n全部 3 组 E2 专题实验图已导出完成!\n');
