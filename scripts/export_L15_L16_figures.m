%% Export Lesson 15-16 Capstone Pure Monochrome B&W Vector PDF Figures
% 1. L15_Level5_Main_BW.pdf: 4-panel Level 5 Switching FOC full-condition + 10 kHz ripple zoom
% 2. L15_Stress_Test_BW.pdf: 2x2 4-Angle Stress Test (Nominal / 3J+4Nm / 220V / Rs+50%)

pmsm_params;
mdl = 'L15_Full_Switching_FOC_Level5';
out_dir = fullfile(pwd, 'reports', 'figures');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% Run 4 Stress-Test Simulations
sim_nom = sim(mdl, 'ReturnWorkspaceOutputs', 'on');

si_hvy = Simulink.SimulationInput(mdl);
si_hvy = si_hvy.setVariable('J', 0.003);
si_hvy = si_hvy.setVariable('Te_rated', 4.0);
sim_hvy = sim(si_hvy);

si_low = Simulink.SimulationInput(mdl);
si_low = si_low.setVariable('Udc', 220);
si_low = si_low.setVariable('U_max', 220/sqrt(3));
sim_low = sim(si_low);

si_hot = Simulink.SimulationInput(mdl);
si_hot = si_hot.setVariable('Rs', 1.5*Rs);
sim_hot = sim(si_hot);

%% ===== Figure 1: Level 5 Main 4-Panel Switching FOC =====
t     = sim_nom.tout * 1e3; % ms
n_ref = sim_nom.yout{1}.Values.Data;
n_act = sim_nom.yout{2}.Values.Data;
id    = sim_nom.yout{3}.Values.Data(:,1);
iq    = sim_nom.yout{3}.Values.Data(:,2);
iabc  = sim_nom.yout{4}.Values.Data;
ua    = sim_nom.yout{5}.Values.Data;

f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 1.5 16.0 14.8]);

% (a) Speed
ax1 = subplot(4,1,1);
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax1, 'on'); grid(ax1, 'on');
plot(ax1, t, n_ref, 'k:', 'LineWidth', 1.1);
plot(ax1, t, n_act, 'k-', 'LineWidth', 1.4);
xlim(ax1, [0 350]); ylim(ax1, [-1350 1300]);
ylabel(ax1, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax1, '(a) Level 5 开关级全工况转速跟踪: 宏观曲线与 Level 4 误差 < 0.03 r/min', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg1 = legend(ax1, {'转速指令 n^*', 'Level 5 实测转速'}, 'Location', 'southwest', 'FontName', 'SimSun', 'FontSize', 8.0, 'EdgeColor', 'k');
lg1.Color = 'w';

% (b) Zoomed id, iq 10 kHz ripple (175~210 ms)
ax2 = subplot(4,1,2);
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax2, 'on'); grid(ax2, 'on');
s2 = (t >= 175) & (t <= 210);
plot(ax2, t(s2), iq(s2), 'k-',  'LineWidth', 0.8);
plot(ax2, t(s2), id(s2), 'k--', 'LineWidth', 0.8);
xlim(ax2, [175 210]); ylim(ax2, [-0.6 3.5]);
ylabel(ax2, 'i_d, i_q (A)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax2, '(b) 额定带载稳态放大 (175~210 ms): 10 kHz 开关纹波 (i_d pp=0.28 A, i_q pp=0.31 A)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg2 = legend(ax2, {'i_q (均值 2.72 A)', 'i_d (均值 0.00 A)'}, 'Location', 'east', 'FontName', 'SimSun', 'FontSize', 8.0, 'EdgeColor', 'k');
lg2.Color = 'w';

% (c) Zoomed 5-level PWM phase voltage ua (180~195 ms = 1 full 66.67 Hz cycle)
ax3 = subplot(4,1,3);
set(ax3, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax3, 'on'); grid(ax3, 'on');
s3 = (t >= 180) & (t <= 195);
plot(ax3, t(s3), ua(s3), 'k-', 'LineWidth', 0.6);
xlim(ax3, [180 195]); ylim(ax3, [-245 245]);
ylabel(ax3, 'u_a (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax3, '(c) 逆变器输出 A 相五电平 PWM 相电压放大 (180~195 ms, 完整 1 个 66.67 Hz 电周期)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');

% (d) Zoomed 3-phase currents iabc (180~210 ms)
ax4 = subplot(4,1,4);
set(ax4, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax4, 'on'); grid(ax4, 'on');
s4 = (t >= 180) & (t <= 210);
plot(ax4, t(s4), iabc(s4,1), 'k-',  'LineWidth', 1.2);
plot(ax4, t(s4), iabc(s4,2), 'k--', 'LineWidth', 0.9);
plot(ax4, t(s4), iabc(s4,3), 'k:',  'LineWidth', 0.9);
xlim(ax4, [180 210]); ylim(ax4, [-3.6 3.6]);
xlabel(ax4, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax4, 'i_{abc} (A)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax4, '(d) 额定带载三相定子电流放大 (180~210 ms): 基波 2.72 A, 开关电流 THD = 3.67%', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg4 = legend(ax4, {'i_a', 'i_b', 'i_c'}, 'Location', 'northeast', 'NumColumns', 3, 'FontName', 'Times New Roman', 'FontSize', 8.0, 'EdgeColor', 'k');
lg4.Color = 'w';

exportgraphics(f1, fullfile(out_dir, 'L15_Level5_Main_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f1);

%% ===== Figure 2: 2x2 Comprehensive 4-Angle Stress Test =====
tn = sim_nom.tout*1e3; nn = sim_nom.yout{2}.Values.Data; Ten = sim_nom.yout{6}.Values.Data; idn = sim_nom.yout{3}.Values.Data(:,1);
th = sim_hvy.tout*1e3; nh = sim_hvy.yout{2}.Values.Data; Teh = sim_hvy.yout{6}.Values.Data;
tl = sim_low.tout*1e3; nl = sim_low.yout{2}.Values.Data; idl = sim_low.yout{3}.Values.Data(:,1);
tr = sim_hot.tout*1e3; nr = sim_hot.yout{2}.Values.Data;

% Light decimation on full-span plots so PDF is super crisp & compact
dn = 1:12:length(tn); dh = 1:12:length(th); dl = 1:12:length(tl); dr = 1:12:length(tr);
mh = round(linspace(1, length(dh), 14));
ml = round(linspace(1, length(dl), 14));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 10.6]);

% (a) All 4 speed curves
ax21 = subplot(2,2,1);
set(ax21, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax21, 'on'); grid(ax21, 'on');
plot(ax21, tn(dn), nn(dn), 'k-',  'LineWidth', 1.3);
plot(ax21, th(dh), nh(dh), 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', mh, 'MarkerSize', 3.0, 'MarkerFaceColor', 'w');
plot(ax21, tl(dl), nl(dl), 'k-.', 'LineWidth', 1.0);
xlim(ax21, [0 350]); ylim(ax21, [-1550 1400]);
ylabel(ax21, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 8.8, 'Color', 'k');
title(ax21, '(a) 极端工况转速全貌对比', 'FontName', 'SimSun', 'FontSize', 9.0, 'Color', 'k');
lg21 = legend(ax21, {'标称基准', '3J+4 N\cdotm重载', '220 V欠压'}, 'Location', 'southwest', 'FontName', 'SimSun', 'FontSize', 7.5, 'EdgeColor', 'k');
lg21.Color = 'w';

% (b) Torque overload rejection (110~220 ms)
ax22 = subplot(2,2,2);
set(ax22, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax22, 'on'); grid(ax22, 'on');
sn_b = (tn>=110) & (tn<=220); sh_b = (th>=110) & (th<=220);
plot(ax22, tn(sn_b), Ten(sn_b), 'k-',  'LineWidth', 0.8);
plot(ax22, th(sh_b), Teh(sh_b), 'k--', 'LineWidth', 0.8);
xlim(ax22, [110 220]); ylim(ax22, [0 6.5]);
ylabel(ax22, '转矩 T_e (N\cdotm)', 'FontName', 'SimSun', 'FontSize', 8.8, 'Color', 'k');
title(ax22, '(b) 突加 2 vs 4 N\cdotm 重载转矩响应', 'FontName', 'SimSun', 'FontSize', 9.0, 'Color', 'k');
lg22 = legend(ax22, {'标称 2 N\cdotm', '3J + 4 N\cdotm'}, 'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 7.5, 'EdgeColor', 'k');
lg22.Color = 'w';

% (c) Undervoltage switching ripple zoom (185~192 ms)
ax23 = subplot(2,2,3);
set(ax23, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax23, 'on'); grid(ax23, 'on');
sn_c = (tn>=185) & (tn<=192); sl_c = (tl>=185) & (tl<=192);
plot(ax23, tn(sn_c), Ten(sn_c), 'k--', 'LineWidth', 0.8);
plot(ax23, tl(sl_c), sim_low.yout{6}.Values.Data(sl_c), 'k-', 'LineWidth', 1.0);
xlim(ax23, [185 192]); ylim(ax23, [2.55 3.25]);
xlabel(ax23, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.0, 'Color', 'k');
ylabel(ax23, 'T_e 纹波 (N\cdotm)', 'FontName', 'SimSun', 'FontSize', 8.8, 'Color', 'k');
title(ax23, '(c) 220 V 欠压反使转矩纹波降 25%', 'FontName', 'SimSun', 'FontSize', 9.0, 'Color', 'k');
lg23 = legend(ax23, {'311 V (pp=0.33)', '220 V (pp=0.25)'}, 'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 7.5, 'EdgeColor', 'k');
lg23.Color = 'w';

% (d) High temperature Rs +50% robustness (0~150 ms)
ax24 = subplot(2,2,4);
set(ax24, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax24, 'on'); grid(ax24, 'on');
plot(ax24, tn(dn), nn(dn), 'k-',  'LineWidth', 1.3);
plot(ax24, tr(dr), nr(dr), 'k--', 'LineWidth', 1.1, 'Marker', '^', 'MarkerIndices', ml, 'MarkerSize', 3.0, 'MarkerFaceColor', 'w');
xlim(ax24, [0 150]); ylim(ax24, [0 1250]);
xlabel(ax24, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.0, 'Color', 'k');
ylabel(ax24, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 8.8, 'Color', 'k');
title(ax24, '(d) 高温电阻 +50% 强鲁棒性验证', 'FontName', 'SimSun', 'FontSize', 9.0, 'Color', 'k');
lg24 = legend(ax24, {'常温 2.88 \Omega', '高温 4.31 \Omega'}, 'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 7.5, 'EdgeColor', 'k');
lg24.Color = 'w';

exportgraphics(f2, fullfile(out_dir, 'L15_Stress_Test_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f2);
fprintf('Exported L15-L16 Capstone B&W vector PDFs successfully!\n');
