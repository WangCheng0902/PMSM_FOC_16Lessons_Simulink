%% E1 验证脚本: L17_STM32G4_Discrete_FOC vs L15 连续域基准三组对比实验
% 实验 A: 标称全工况对标 (L15 连续 double vs L17 双速离散 single + 1.5*Ts 补偿 + 圆形限幅)
% 实验 B: 1.5*Ts 超前角补偿 关 vs 开 (高速 2000 rpm 下观察 d 轴耦合串扰)
% 实验 C: 圆形矢量限幅 vs 正方形单轴限幅 (核对合成电压矢量幅值 <= 179.56 V)

cd(fileparts(mfilename('fullpath')));
pmsm_params_stm32g4;
set_param(0, 'ErrorIfLoadNewModel', 'off');

mdl15 = 'L15_Full_Switching_FOC_Level5';
mdl17 = 'L17_STM32G4_Discrete_FOC';
load_system(fullfile(fileparts(pwd), 'models', [mdl15 '.slx']));
load_system(fullfile(fileparts(pwd), 'models', [mdl17 '.slx']));

% --- 实验 A: 标称基准对标 (0 -> +1000 -> -1000 rpm, 120ms 加 2 N*m) ---
fprintf('\n[1/4] 运行 L15 连续域基准...\n');
sim15 = sim(mdl15, 'ReturnWorkspaceOutputs', 'on');

fprintf('[2/4] 运行 L17 离散 single (k_delay_comp=1, circle_lim=1)...\n');
si17_on = Simulink.SimulationInput(mdl17);
si17_on = si17_on.setVariable('k_delay_comp', single(1.0));
si17_on = si17_on.setVariable('use_circle_lim', single(1.0));
sim17 = sim(si17_on);

% --- 实验 B: 1.5*Ts 超前角补偿 关 vs 开 (高速 2000 rpm, 无负载 0.15 s) ---
fprintf('[3/4] 运行高速 2000 rpm 1.5*Ts 补偿对比 (OFF vs ON)...\n');
si_off = Simulink.SimulationInput(mdl17);
si_off = si_off.setVariable('n_rated', 2000);
si_off = si_off.setVariable('Te_rated', 0.0);
si_off = si_off.setVariable('k_delay_comp', single(0.0));
si_off = si_off.setVariable('use_circle_lim', single(1.0));
si_off = si_off.setModelParameter('StopTime', '0.18');
sim_off = sim(si_off);

si_on = Simulink.SimulationInput(mdl17);
si_on = si_on.setVariable('n_rated', 2000);
si_on = si_on.setVariable('Te_rated', 0.0);
si_on = si_on.setVariable('k_delay_comp', single(1.0));
si_on = si_on.setVariable('use_circle_lim', single(1.0));
si_on = si_on.setModelParameter('StopTime', '0.18');
sim_on = sim(si_on);

% --- 实验 C: 正方形限幅 vs 圆形限幅 (大阶跃启动瞬间看合成电压幅值) ---
fprintf('[4/4] 运行正方形 vs 圆形限幅对比...\n');
si_sq = Simulink.SimulationInput(mdl17);
si_sq = si_sq.setVariable('use_circle_lim', single(0.0));
si_sq = si_sq.setVariable('k_delay_comp', single(1.0));
sim_sq = sim(si_sq);

%% 提取量化验收指标 (统一使用各信号自带的 .Values.Time, 兼容双速离散采样)
function s = metrics_nom(sim_obj)
    t_n  = sim_obj.yout{2}.Values.Time;
    n    = double(sim_obj.yout{2}.Values.Data);
    t_i  = sim_obj.yout{3}.Values.Time;
    id   = double(sim_obj.yout{3}.Values.Data(:,1));
    iq   = double(sim_obj.yout{3}.Values.Data(:,2));
    t_Te = sim_obj.yout{6}.Values.Time;
    Te   = double(sim_obj.yout{6}.Values.Data);
    s1 = (t_n >= 0.01) & (t_n < 0.12);
    pk1 = max(n(s1)); s.os1 = (pk1 - 1000) / 10; s.pk1 = pk1;
    i90 = find(s1 & n >= 900, 1); s.r90 = (t_n(i90) - 0.01) * 1e3;
    s2 = (t_n >= 0.12) & (t_n < 0.22);
    s.drp = 1000 - min(n(s2));
    ss_i  = (t_i >= 0.18) & (t_i <= 0.21);
    ss_Te = (t_Te >= 0.18) & (t_Te <= 0.21);
    s.id_pp = max(id(ss_i)) - min(id(ss_i));
    s.iq_pp = max(iq(ss_i)) - min(iq(ss_i));
    s.Te_pp = max(Te(ss_Te)) - min(Te(ss_Te));
    s3 = (t_n >= 0.22);
    s.pk3 = min(n(s3));
end

m15 = metrics_nom(sim15);
m17 = metrics_nom(sim17);

% 高速稳态 120~170 ms id 绝对均值与峰峰值 (使用 id 自身的时间轴)
t_hi_off  = sim_off.yout{3}.Values.Time;
t_hi_on   = sim_on.yout{3}.Values.Time;
ss_hi_off = (t_hi_off >= 0.12) & (t_hi_off <= 0.17);
ss_hi_on  = (t_hi_on  >= 0.12) & (t_hi_on  <= 0.17);
id_hi_off = double(sim_off.yout{3}.Values.Data(:,1));
id_hi_on  = double(sim_on.yout{3}.Values.Data(:,1));

% 合成电压幅值 (ud'^2 + uq'^2)^(1/2)
t_u_circ  = sim17.yout{7}.Values.Time;
udq_circ  = double(sim17.yout{7}.Values.Data);
umag_circ = sqrt(udq_circ(:,1).^2 + udq_circ(:,2).^2);
t_u_sq    = sim_sq.yout{7}.Values.Time;
udq_sq    = double(sim_sq.yout{7}.Values.Data);
umag_sq   = sqrt(udq_sq(:,1).^2 + udq_sq(:,2).^2);

fprintf('\n=== E1 (L17 STM32G4 双速离散 single) 定量验收报告 ===\n');
fprintf('[实验 A: L15 连续 double vs L17 离散 single]\n');
fprintf('  启动 90%% 上升:   L15=%.2f ms  | L17=%.2f ms\n', m15.r90, m17.r90);
fprintf('  启动峰值/超调:    L15=%.2f rpm (%.2f%%) | L17=%.2f rpm (%.2f%%)\n', m15.pk1, m15.os1, m17.pk1, m17.os1);
fprintf('  突加 2Nm 跌落:    L15=%.2f rpm | L17=%.2f rpm\n', m15.drp, m17.drp);
fprintf('  满速反转峰值:     L15=%.2f rpm | L17=%.2f rpm\n', m15.pk3, m17.pk3);
fprintf('  控制器侧 id/iq 纹波: L15=%.3f/%.3f A (连续) | L17=%.3f/%.3f A (10kHz 同步采样)\n', m15.id_pp, m15.iq_pp, m17.id_pp, m17.iq_pp);
fprintf('  物理电机 Te 纹波:    L15=%.3f N*m | L17=%.3f N*m\n', m15.Te_pp, m17.Te_pp);

fprintf('\n[实验 B: 高速 2000 rpm 下 1.5*Ts 超前角补偿对比 (120~170 ms)]\n');
fprintf('  补偿 OFF: |id|均值=%.4f A, id峰峰值=%.3f A, 启动峰值=%.2f rpm\n', ...
    mean(abs(id_hi_off(ss_hi_off))), max(id_hi_off(ss_hi_off))-min(id_hi_off(ss_hi_off)), max(double(sim_off.yout{2}.Values.Data(sim_off.yout{2}.Values.Time<0.12))));
fprintf('  补偿 ON : |id|均值=%.4f A, id峰峰值=%.3f A, 启动峰值=%.2f rpm\n', ...
    mean(abs(id_hi_on(ss_hi_on))),  max(id_hi_on(ss_hi_on))-min(id_hi_on(ss_hi_on)),   max(double(sim_on.yout{2}.Values.Data(sim_on.yout{2}.Values.Time<0.12))));

fprintf('\n[实验 C: 合成电压矢量幅值最大值 (SVPWM 内切圆上限 = %.2f V)]\n', U_max);
fprintf('  正方形限幅 max|u_dq|: %.2f V (超出内切圆 %.2f V!)\n', max(umag_sq), max(umag_sq)-U_max);
fprintf('  圆形限幅   max|u_dq|: %.2f V (严格 <= %.2f V)\n', max(umag_circ), U_max);

%% 绘制并保存 2x2 高清对比图 (黑白打印友好)
fig_dir = fullfile(fileparts(pwd), 'reports', 'latex', 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 60 1040 680]);

subplot(2,2,1);
plot(sim15.yout{2}.Values.Time*1e3, double(sim15.yout{2}.Values.Data), 'k-',  'LineWidth', 1.4); hold on;
plot(sim17.yout{2}.Values.Time*1e3, double(sim17.yout{2}.Values.Data), 'r--', 'LineWidth', 1.2);
xlim([0 350]); grid on; xlabel('时间 t / ms'); ylabel('转速 n / (r/min)');
title('(a) 实验 A: L15 连续域 vs L17 离散 single 标称转速');
legend('L15 连续 double', 'L17 离散 single', 'Location', 'southwest');

subplot(2,2,2);
plot(sim15.yout{6}.Values.Time*1e3, double(sim15.yout{6}.Values.Data), 'k-',  'LineWidth', 1.0); hold on;
plot(sim17.yout{6}.Values.Time*1e3, double(sim17.yout{6}.Values.Data), 'b--', 'LineWidth', 1.0);
xlim([180 192]); grid on; xlabel('时间 t / ms'); ylabel('T_e / (N\cdotm)');
title('(b) 实验 A: 额定带载稳态转矩纹波放大 (物理侧一致)');
legend('L15 连续', 'L17 离散', 'Location', 'best');

subplot(2,2,3);
plot(t_hi_off*1e3, id_hi_off, 'k--', 'LineWidth', 1.1); hold on;
plot(t_hi_on*1e3,  id_hi_on,  'b-',  'LineWidth', 1.1);
xlim([20 180]); grid on; xlabel('时间 t / ms'); ylabel('i_d / A');
title('(c) 实验 B: 高速 2000 rpm 下 1.5 T_s 补偿 OFF vs ON');
legend('补偿 OFF', '补偿 ON', 'Location', 'best');

subplot(2,2,4);
plot(t_u_sq*1e3,   umag_sq,   'k--', 'LineWidth', 1.2); hold on;
plot(t_u_circ*1e3, umag_circ, 'r-',  'LineWidth', 1.2);
yline(U_max, 'k:', sprintf('内切圆 %.1f V', U_max), 'LineWidth', 1.0, 'LabelHorizontalAlignment', 'right');
xlim([5 35]); grid on; xlabel('时间 t / ms'); ylabel('|u_{dq}| / V');
title('(d) 实验 C: 启动瞬间电压幅值 (方形越界 vs 圆形限幅)');
legend('正方形限幅', '圆形限幅', 'Location', 'best');

out_png = fullfile(fig_dir, 'L17_STM32G4_Experiments.png');
exportgraphics(fig, out_png, 'Resolution', 200);
export_vector_fig(fig, strrep(out_png, '.png', '.pdf'));
close(fig);
fprintf('\n已导出实验对比图: %s\n', out_png);
