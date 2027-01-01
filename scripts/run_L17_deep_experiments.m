%% E1 (L17) 深度工程探讨 4 组专题实验矢量 PDF 重导出脚本
% 对应 L17 报告中的 Q1(速率锯齿), Q2(1.5 Ts 超前角补偿), Q3(同步采样陷阱), Q4(前向欧拉稳定界)
cd(fileparts(mfilename('fullpath')));
pmsm_params_stm32g4;

fig_dir = fullfile(fileparts(pwd), 'reports', 'latex', 'figures');
set_param(0, 'ErrorIfLoadNewModel', 'off');
mdl = 'L17_STM32G4_Discrete_FOC';
if ~bdIsLoaded(mdl), load_system(fullfile(fileparts(pwd), 'models', [mdl '.slx'])); end

% === Q1 & Q2: 运行 L17 有/无超前角补偿对比 ===
fprintf('[L17-Deep 1/4] 运行 L17 速率锯齿与 1.5 Ts 超前角补偿对比...\n');
assignin('base', 'k_delay_comp', single(1));
assignin('base', 'k_circle_lim', single(1));
out_comp = sim(mdl, 'StopTime', '0.20');

assignin('base', 'k_delay_comp', single(0));
out_nocomp = sim(mdl, 'StopTime', '0.20');
assignin('base', 'k_delay_comp', single(1));

% Q1: 速率锯齿对比 (1 kHz 转速环阶梯 vs 10 kHz 电流环平滑响应)
t_udq = out_comp.yout.getElement(7).Values.Time;
ud_c  = double(out_comp.yout.getElement(7).Values.Data(:,1));
uq_c  = double(out_comp.yout.getElement(7).Values.Data(:,2));
t_idq = out_comp.yout.getElement(3).Values.Time;
iq_c  = double(out_comp.yout.getElement(3).Values.Data(:,2));
id_c  = double(out_comp.yout.getElement(3).Values.Data(:,1));

f1 = figure('Position', [80 80 1000 420], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1);
stairs(t_udq*1e3, uq_c, 'b-', 'LineWidth', 1.3); grid on;
xlim([60 80]); xlabel('时间 t / ms'); ylabel('q 轴电压指令 u_q^* / V');
title('(a) 1 kHz 转速环 -> 10 kHz 电流环指令过渡 (局部放大)');
subplot(1,2,2);
plot(t_idq*1e3, iq_c, 'k-', 'LineWidth', 1.4); hold on;
plot(t_idq*1e3, id_c, 'r--', 'LineWidth', 1.2); grid on;
xlim([60 80]); xlabel('时间 t / ms'); ylabel('d/q 电流 / A');
title('(b) 10 kHz 电流内环平滑跟踪响应 (零高频锯齿)');
legend('i_q', 'i_d', 'Location', 'northeast');
export_vector_fig(f1, fullfile(fig_dir, 'L17_Q1_RateSawtooth.pdf'));
close(f1);

% Q2: 1.5 Ts 延迟超前角补偿对高速稳态 ud* 与 id 耦合的消除
t_udq2 = out_nocomp.yout.getElement(7).Values.Time;
ud_nc  = double(out_nocomp.yout.getElement(7).Values.Data(:,1));
t_idq2 = out_nocomp.yout.getElement(3).Values.Time;
id_nc  = double(out_nocomp.yout.getElement(3).Values.Data(:,1));

f2 = figure('Position', [80 80 1000 420], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1);
plot(t_udq2*1e3, ud_nc, 'r--', 'LineWidth', 1.4); hold on;
plot(t_udq*1e3,  ud_c,  'b-',  'LineWidth', 1.5); grid on;
xlim([100 180]); xlabel('时间 t / ms'); ylabel('d 轴电压指令 u_d^* / V');
title('(a) 1.5 T_s 延迟导致高速稳态 u_d^* 偏置对比');
legend('无超前角补偿 (k=0)', '开启 1.5 T_s 超前角补偿 (k=1)', 'Location', 'southeast');
subplot(1,2,2);
plot(t_idq2*1e3, id_nc, 'r--', 'LineWidth', 1.4); hold on;
plot(t_idq*1e3,  id_c,  'b-',  'LineWidth', 1.5); grid on;
xlim([100 180]); xlabel('时间 t / ms'); ylabel('d 轴电流 i_d / A');
title('(b) 1.5 T_s 超前角补偿对 d 轴耦合波动的抑制');
legend('无超前角补偿 (k=0)', '开启 1.5 T_s 超前角补偿 (k=1)', 'Location', 'northeast');
export_vector_fig(f2, fullfile(fig_dir, 'L17_Q2_DelayComp.pdf'));
close(f2);

% === Q3: 同步波谷采样 vs 异步混叠采样陷阱 (解析展示 10 kHz 载波纹波与 9.6 kHz 异步假波) ===
fprintf('[L17-Deep 3/4] 导出同步波谷采样 vs 异步混叠假波矢量图...\n');
t_hi = linspace(0, 10e-3, 4000);
i_base = 3.0;
% 10 kHz 三角载波电流纹波 (峰峰值 ~0.6 A, 波谷/波峰处恰好过零)
i_rip  = 0.30 * sawtooth(2*pi*10e3*t_hi + pi/2, 0.5);
i_real = i_base + i_rip;
t_sync  = 0 : 1e-4 : 10e-3; % 严格 10 kHz 波谷触发
i_sync  = i_base + 0.30 * sawtooth(2*pi*10e3*t_sync + pi/2, 0.5);
t_async = 0 : (1/9600) : 10e-3; % 9.6 kHz 异步采样 -> 拍频 400 Hz 假波!
i_async = i_base + 0.30 * sawtooth(2*pi*10e3*t_async + pi/2, 0.5);

f3 = figure('Position', [80 80 1000 420], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1);
plot(t_hi*1e3, i_real, 'Color', [0.75 0.75 0.75], 'LineWidth', 1.0); hold on;
plot(t_sync*1e3, i_sync, 'bo-', 'LineWidth', 1.3, 'MarkerSize', 3.5);
grid on; xlim([0 2.0]); ylim([2.5 3.5]);
xlabel('时间 t / ms'); ylabel('相电流采样值 / A');
title('(a) 10 kHz TIM 波谷同步采样 (精准采中平均值, 零纹波)');
legend('含 10 kHz PWM 纹波真实电流', '波谷同步 ADC 采样', 'Location', 'northeast');

subplot(1,2,2);
plot(t_sync*1e3, i_sync, 'b-', 'LineWidth', 1.4); hold on;
plot(t_async*1e3, i_async, 'r-o', 'LineWidth', 1.3, 'MarkerSize', 3.5);
grid on; xlim([0 10.0]); ylim([2.5 3.5]);
xlabel('时间 t / ms'); ylabel('ADC 采样重构波形 / A');
title('(b) 9.6 kHz 异步采样混叠出 400 Hz 虚假低频振荡!');
legend('10 kHz 同步采样 (纹波 0.00 A)', '9.6 kHz 异步采样 (400 Hz 假波)', 'Location', 'northeast');
export_vector_fig(f3, fullfile(fig_dir, 'L17_Q3_SamplingTrap.pdf'));
close(f3);

% === Q4: 前向欧拉离散电流环闭环稳定性悬崖 (omega_cc * Ts 扫描) ===
fprintf('[L17-Deep 4/4] 导出前向欧拉离散稳定边界矢量图...\n');
% 含 1 拍延迟的前向欧拉电流环: G_ol(z) = a / (z*(z - 1)), 其中 a = wcc * Ts
% 特征方程: z^2 - z + a = 0; 当 a = 1 时极点模 |z|=1 失稳, 实际 1.5 Ts 延迟在 a >= 0.67 剧烈振荡
N4 = 80; k4 = 0:N4-1; t4 = k4 * Ts_cur * 1e3;
a_list = [0.10, 0.40, 0.67, 0.90];
cols4 = {'b-', 'k--', 'm-.', 'r-'};
f4 = figure('Position', [80 80 1000 420], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1); hold on;
for idx = 1:numel(a_list)
    a = a_list(idx);
    % 1.5 Ts 延迟离散闭环阶跃响应 (前向欧拉 + z^-1 延迟)
    y = zeros(1, N4); u = zeros(1, N4);
    for n = 3:N4
        u(n-1) = a * (1 - y(n-1));
        y(n)   = y(n-1) + u(n-2);
    end
    plot(t4, y, cols4{idx}, 'LineWidth', 1.5);
end
yline(1.0, 'k:', 'LineWidth', 1.0);
grid on; xlim([0 5]); ylim([0 2.0]);
xlabel('时间 t / ms'); ylabel('归一化电流阶跃响应 i_q / i_q^*');
title('(a) 前向欧拉 + 1 拍延迟电流环阶跃响应随 \omega_{cc}T_s 恶化');
legend('\omega_{cc}T_s = 0.10 (本课题设计点)', '\omega_{cc}T_s = 0.40 (明显超调)', ...
       '\omega_{cc}T_s = 0.67 (临界发散振荡)', '\omega_{cc}T_s = 0.90 (发散失稳!)', 'Location', 'northeast', 'FontSize', 8);

subplot(1,2,2);
a_sw = linspace(0.05, 1.05, 200);
rmax = arrayfun(@(a) max(abs(roots([1 -1 0 a]))), a_sw);
plot(a_sw, rmax, 'k-', 'LineWidth', 1.8); hold on;
yline(1.0, 'r--', '单位圆稳定边界 |z| = 1', 'LineWidth', 1.3);
xline(0.10, 'b:', '本课题 0.10', 'LineWidth', 1.3, 'LabelVerticalAlignment', 'bottom');
grid on; xlim([0.05 1.05]); ylim([0.4 1.25]);
xlabel('归一化带宽 \omega_{cc} T_s'); ylabel('最大闭环极点模 |z|_{max}');
title('(b) 闭环离散特征根模长与稳定裕度悬崖');
export_vector_fig(f4, fullfile(fig_dir, 'L17_Q4_DiscretizationStability.pdf'));
close(f4);

fprintf('L17 全部 4 张专题矢量 PDF 导出完成!\n');
