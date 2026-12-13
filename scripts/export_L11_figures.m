%% Export Lesson 11 Pure Monochrome B&W Vector PDF Figures
% 1. L11_Speed_PI_Main_BW.pdf: Simulink L11_Speed_Loop_PI (AW ON vs OFF, iq_ref, Te vs TL)
% 2. L11_Extra_Speed_BW.pdf: Extra Exp A (5J Windup), Exp B (PI vs IP), Exp C (wcs=200 vs 800)

pmsm_params;
out_dir = fullfile(pwd, 'reports', 'figures');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% ===== Figure 1: Main Simulink Simulation (L11_Speed_Loop_PI.slx) =====
sim_aw = sim('L11_Speed_Loop_PI', 'ReturnWorkspaceOutputs', 'on');
t1     = sim_aw.tout * 1e3; % ms
n_ref1 = sim_aw.yout{1}.Values.Data;
n_act1 = sim_aw.yout{2}.Values.Data;
iq1    = sim_aw.yout{3}.Values.Data;
Te1    = sim_aw.yout{4}.Values.Data;

si = Simulink.SimulationInput('L11_Speed_Loop_PI');
si = si.setVariable('Kb_spd', 0);
sim_noaw = sim(si);
t0     = sim_noaw.tout * 1e3; % ms
n_act0 = sim_noaw.yout{2}.Values.Data;
iq0    = sim_noaw.yout{3}.Values.Data;

idx0 = round(linspace(1, length(t0), 18));
idx1 = round(linspace(1, length(t1), 18));

f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 13.0]);

% (a) Speed tracking
ax1 = subplot(3,1,1);
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax1, 'on'); grid(ax1, 'on');
plot(ax1, t1, n_ref1, 'k:', 'LineWidth', 1.1);
plot(ax1, t0, n_act0, 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', idx0, ...
    'MarkerSize', 3.6, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
plot(ax1, t1, n_act1, 'k-', 'LineWidth', 1.4);
xlim(ax1, [0 350]); ylim(ax1, [0 1280]);
ylabel(ax1, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
title(ax1, '(a) 转速跟踪、120 ms 突加 2 N\cdotm 负载与 250 ms 降速波形', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg1 = legend(ax1, {'转速指令 n^*', '无抗饱和 (K_b=0)', '反计算抗饱和 (K_b=40)'}, ...
    'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.5, 'Box', 'on', 'EdgeColor', 'k');
lg1.Color = 'w';

% (b) iq_ref with +/- I_max saturation
ax2 = subplot(3,1,2);
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax2, 'on'); grid(ax2, 'on');
plot(ax2, t0, iq0, 'k--', 'LineWidth', 1.0, 'Marker', 's', 'MarkerIndices', idx0, ...
    'MarkerSize', 3.5, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
plot(ax2, t1, iq1, 'k-', 'LineWidth', 1.4);
yline(ax2, 15, 'k-.', 'LineWidth', 0.9);
yline(ax2, -15, 'k-.', 'LineWidth', 0.9);
xlim(ax2, [0 350]); ylim(ax2, [-18 19]);
ylabel(ax2, '指令电流 i_q^* (A)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
title(ax2, '(b) 转速环输出电流指令 i_q^* 及 \pm 15 A 限流保护', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg2 = legend(ax2, {'无抗饱和', '反计算抗饱和', '\pm I_{max} = \pm 15 A'}, ...
    'Location', 'northeast', 'NumColumns', 3, 'FontName', 'SimSun', 'FontSize', 8.2, 'Box', 'on', 'EdgeColor', 'k');
lg2.Color = 'w';

% (c) Te vs TL
ax3 = subplot(3,1,3);
set(ax3, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax3, 'on'); grid(ax3, 'on');
plot(ax3, t1, Te1, 'k-', 'LineWidth', 1.4);
plot(ax3, t1, 2.0*(t1>=120), 'k--', 'LineWidth', 1.2, 'Marker', '^', 'MarkerIndices', idx1, ...
    'MarkerSize', 3.6, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
xlim(ax3, [0 350]); ylim(ax3, [-14 19]);
xlabel(ax3, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax3, '转矩 (N\cdotm)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
title(ax3, '(c) 电磁转矩 T_e 与外部负载转矩 T_L 动态平衡', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg3 = legend(ax3, {'电磁转矩 T_e', '负载转矩 T_L'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.5, 'Box', 'on', 'EdgeColor', 'k');
lg3.Color = 'w';

exportgraphics(f1, fullfile(out_dir, 'L11_Speed_PI_Main_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f1);

%% ===== Figure 2: Extra Experiments A (5J Windup), B (PI vs IP), C (Bandwidth Conflict) =====
opts = odeset('MaxStep', 1e-4, 'RelTol', 1e-6);
rpm = @(wm) wm * 30 / pi;

% Exp A: 5J
J_big = 5 * J;
Kpw_big = J_big * wcs / Kt; Kiw_big = Kpw_big * wcs / h_spd; Kb_big = Kiw_big / Kpw_big;
[tA0, xA0] = ode45(@(t,x) spd_ode_bw(t, x, J_big, B, Kt, wcc, Kpw_big, Kiw_big, 0,      I_max, 'PI', 0), [0 0.30], [0;0;0], opts);
[tA1, xA1] = ode45(@(t,x) spd_ode_bw(t, x, J_big, B, Kt, wcc, Kpw_big, Kiw_big, Kb_big, I_max, 'PI', 0), [0 0.30], [0;0;0], opts);

% Exp B: PI vs IP
[tB_pi, xB_pi] = ode45(@(t,x) spd_ode_bw(t, x, J, B, Kt, wcc, Kp_spd, Ki_spd, Kb_spd, I_max, 'PI', 1), [0 0.30], [0;0;0], opts);
[tB_ip, xB_ip] = ode45(@(t,x) spd_ode_bw(t, x, J, B, Kt, wcc, Kp_spd, Ki_spd, Kb_spd, I_max, 'IP', 1), [0 0.30], [0;0;0], opts);

% Exp C: wcs = 200 vs 800
wcs_bad = 800; Kpw_bad = J * wcs_bad / Kt; Kiw_bad = Kpw_bad * wcs_bad / h_spd; Kb_bad = Kiw_bad / Kpw_bad;
[tC0, xC0] = ode45(@(t,x) spd_ode_bw(t, x, J, B, Kt, wcc, Kp_spd,  Ki_spd,  Kb_spd, I_max, 'PI', 0), [0 0.12], [0;0;0], opts);
[tC1, xC1] = ode45(@(t,x) spd_ode_bw(t, x, J, B, Kt, wcc, Kpw_bad, Kiw_bad, Kb_bad, I_max, 'PI', 0), [0 0.12], [0;0;0], opts);

iA0 = round(linspace(1, length(tA0), 16));
iB0 = round(linspace(1, length(tB_pi), 16));
iC1 = round(linspace(1, length(tC1), 16));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 12.6]);

% (a) Exp A
ax21 = subplot(3,1,1);
set(ax21, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax21, 'on'); grid(ax21, 'on');
plot(ax21, tA0*1e3, rpm(xA0(:,1)), 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', iA0, 'MarkerSize', 3.5, 'MarkerFaceColor', 'w');
plot(ax21, tA1*1e3, rpm(xA1(:,1)), 'k-',  'LineWidth', 1.4);
yline(ax21, 1000, 'k:', 'LineWidth', 0.9);
xlim(ax21, [0 300]); ylim(ax21, [0 1650]);
ylabel(ax21, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
title(ax21, '(a) 实验A (5 倍大惯量 5J): 无抗饱和飞冲 (50.4%) vs 反计算抗饱和 (8.6%)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg21 = legend(ax21, {'无抗饱和 (峰值 1504 r/min)', '反计算抗饱和 (峰值 1086 r/min)'}, ...
    'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.3, 'EdgeColor', 'k');
lg21.Color = 'w';

% (b) Exp B
ax22 = subplot(3,1,2);
set(ax22, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax22, 'on'); grid(ax22, 'on');
plot(ax22, tB_pi*1e3, rpm(xB_pi(:,1)), 'k--', 'LineWidth', 1.1, 'Marker', '^', 'MarkerIndices', iB0, 'MarkerSize', 3.5, 'MarkerFaceColor', 'w');
plot(ax22, tB_ip*1e3, rpm(xB_ip(:,1)), 'k-',  'LineWidth', 1.4);
yline(ax22, 1000, 'k:', 'LineWidth', 0.9);
xlim(ax22, [0 300]); ylim(ax22, [0 1250]);
ylabel(ax22, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
title(ax22, '(b) 实验B (PI vs IP 控制器): 150 ms 突加负载跌落相当, IP 启动严格零超调', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg22 = legend(ax22, {'传统 PI (超调 10.3%)', '改型 IP (超调 0.00%)'}, ...
    'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.3, 'EdgeColor', 'k');
lg22.Color = 'w';

% (c) Exp C
ax23 = subplot(3,1,3);
set(ax23, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax23, 'on'); grid(ax23, 'on');
plot(ax23, tC1*1e3, rpm(xC1(:,1)), 'k--', 'LineWidth', 1.1, 'Marker', 's', 'MarkerIndices', iC1, 'MarkerSize', 3.5, 'MarkerFaceColor', 'w');
plot(ax23, tC0*1e3, rpm(xC0(:,1)), 'k-',  'LineWidth', 1.4);
yline(ax23, 1000, 'k:', 'LineWidth', 0.9);
xlim(ax23, [0 120]); ylim(ax23, [0 1280]);
xlabel(ax23, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax23, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
title(ax23, '(c) 实验C (内外环频带冲突, \omega_{cc}=1000): \omega_{cs}=800 逼近电流环引发振荡', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg23 = legend(ax23, {'频带冲突 (\omega_{cs}=800 rad/s)', '合理分离 (\omega_{cs}=200 rad/s)'}, ...
    'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.3, 'EdgeColor', 'k');
lg23.Color = 'w';

exportgraphics(f2, fullfile(out_dir, 'L11_Extra_Speed_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f2);
fprintf('Exported L11 B&W vector PDFs successfully!\n');

function dx = spd_ode_bw(t, x, J, B, Kt, wcc, Kpw, Kiw, Kb, Imax, mode, load_en)
    wm = x(1); iq = x(2); int_s = x(3);
    wm_ref = (1000 * pi / 30) * (t >= 0.01);
    TL = 2.0 * load_en * (t >= 0.15);
    e = wm_ref - wm;
    if strcmp(mode, 'PI')
        iq_raw = Kpw * e + int_s;
    else
        iq_raw = -Kpw * wm + int_s;
    end
    iq_sat = max(-Imax, min(Imax, iq_raw));
    dint   = Kiw * e + Kb * (iq_sat - iq_raw);
    diq    = wcc * (iq_sat - iq);
    dwm    = (Kt * iq - TL - B * wm) / J;
    dx     = [dwm; diq; dint];
end
