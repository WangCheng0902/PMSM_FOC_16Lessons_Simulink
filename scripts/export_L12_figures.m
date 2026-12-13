%% Export Lesson 12 Pure Monochrome B&W Vector PDF Figures
% 1. L12_FOC_Level4_Main_BW.pdf: 4-panel Simulink L12_DualLoop_FOC_Level4 full-condition benchmark
% 2. L12_Extra_FOC_BW.pdf: 3-panel Extra Exp A (Encoder Offset), B (2500rpm FW), C (Ramp Reversal)

pmsm_params;
out_dir = fullfile(pwd, 'reports', 'figures');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% ===== Figure 1: Main Simulink Simulation (L12_DualLoop_FOC_Level4.slx) =====
sim12 = sim('L12_DualLoop_FOC_Level4', 'ReturnWorkspaceOutputs', 'on');
t     = sim12.tout * 1e3; % ms
n_ref = sim12.yout{1}.Values.Data;
n_act = sim12.yout{2}.Values.Data;
idq   = sim12.yout{3}.Values.Data;
iabc  = sim12.yout{4}.Values.Data;
Te    = sim12.yout{5}.Values.Data;
id = idq(:,1); iq = idq(:,2);

idx = round(linspace(1, length(t), 20));

f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 1.5 16.0 15.2]);

% (a) Speed
ax1 = subplot(4,1,1);
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax1, 'on'); grid(ax1, 'on');
plot(ax1, t, n_ref, 'k:', 'LineWidth', 1.1);
plot(ax1, t, n_act, 'k-', 'LineWidth', 1.4);
xlim(ax1, [0 400]); ylim(ax1, [-1350 1300]);
ylabel(ax1, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax1, '(a) 全工况转速跟踪: 10 ms 启动 (+1000) -> 120 ms 突加 2 N\cdotm -> 240 ms 带载反转 (-1000)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg1 = legend(ax1, {'转速指令 n^*', '实测转速 n'}, 'Location', 'southwest', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg1.Color = 'w';

% (b) dq currents
ax2 = subplot(4,1,2);
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax2, 'on'); grid(ax2, 'on');
plot(ax2, t, iq, 'k-', 'LineWidth', 1.3);
plot(ax2, t, id, 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', idx, 'MarkerSize', 3.2, 'MarkerFaceColor', 'w');
yline(ax2, 15, 'k-.', 'LineWidth', 0.8); yline(ax2, -15, 'k-.', 'LineWidth', 0.8);
xlim(ax2, [0 400]); ylim(ax2, [-18 19]);
ylabel(ax2, 'i_d, i_q (A)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax2, '(b) d-q 轴解耦电流: i_q 在 \pm 15 A 内动态调节, i_d 全程锁定 0.00 A', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg2 = legend(ax2, {'交轴电流 i_q', '直轴电流 i_d (=0)', '\pm I_{max}'}, ...
    'Location', 'northeast', 'NumColumns', 3, 'FontName', 'SimSun', 'FontSize', 8.0, 'EdgeColor', 'k');
lg2.Color = 'w';

% (c) 3-phase currents (plot ia solid, ib dashed, ic dotted so B&W is super clean!)
ax3 = subplot(4,1,3);
set(ax3, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax3, 'on'); grid(ax3, 'on');
plot(ax3, t, iabc(:,1), 'k-',  'LineWidth', 1.0);
plot(ax3, t, iabc(:,2), 'k--', 'LineWidth', 0.8);
plot(ax3, t, iabc(:,3), 'k:',  'LineWidth', 0.8);
xlim(ax3, [0 400]); ylim(ax3, [-18 19]);
ylabel(ax3, 'i_{abc} (A)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax3, '(c) 三相定子电流: 频率随转速自适应, 246.8 ms 过零点相序由 ABC 自动翻转为 ACB', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg3 = legend(ax3, {'i_a', 'i_b', 'i_c'}, 'Location', 'northeast', 'NumColumns', 3, 'FontName', 'Times New Roman', 'FontSize', 8.2, 'EdgeColor', 'k');
lg3.Color = 'w';

% (d) Te vs TL
ax4 = subplot(4,1,4);
set(ax4, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax4, 'on'); grid(ax4, 'on');
plot(ax4, t, Te, 'k-', 'LineWidth', 1.3);
plot(ax4, t, 2.0*(t>=120), 'k--', 'LineWidth', 1.1, 'Marker', '^', 'MarkerIndices', idx, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
xlim(ax4, [0 400]); ylim(ax4, [-19 19]);
xlabel(ax4, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax4, '转矩 (N\cdotm)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax4, '(d) 电磁转矩 T_e 与负载转矩 T_L (反转稳态 T_e = +1.16 N\cdotm 进入第四象限发电制动)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg4 = legend(ax4, {'电磁转矩 T_e', '负载转矩 T_L'}, 'Location', 'northeast', 'NumColumns', 2, 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg4.Color = 'w';

exportgraphics(f1, fullfile(out_dir, 'L12_FOC_Level4_Main_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f1);

%% ===== Figure 2: Extra Experiments A (Offset), B (2500rpm FW), C (Ramp Reversal) =====
opts = odeset('MaxStep', 5e-5, 'RelTol', 1e-6);
rpm = @(wm) wm * 30 / pi;

[tA0, xA0] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0,  0, 'A'), [0 0.25], zeros(6,1), opts);
[tA1, xA1] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 30, 0, 'A'), [0 0.25], zeros(6,1), opts);
[tA2, xA2] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 60, 0, 'A'), [0 0.25], zeros(6,1), opts);

[tB0, xB0] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0,   0, 'B'), [0 0.15], zeros(6,1), opts);
[tB1, xB1] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0, -10, 'B'), [0 0.15], zeros(6,1), opts);

[tC0, xC0] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0, 0, 'C_step'), [0 0.35], zeros(6,1), opts);
[tC1, xC1] = ode45(@(t,x) foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0, 0, 'C_ramp'), [0 0.35], zeros(6,1), opts);

iA1 = round(linspace(1, length(tA1), 16));
iA2 = round(linspace(1, length(tA2), 16));
iB0 = round(linspace(1, length(tB0), 16));
iC0 = round(linspace(1, length(tC0), 16));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 12.6]);

% (a) Exp A
ax21 = subplot(3,1,1);
set(ax21, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax21, 'on'); grid(ax21, 'on');
plot(ax21, tA0*1e3, hypot(xA0(:,1), xA0(:,2)), 'k-',  'LineWidth', 1.3);
plot(ax21, tA1*1e3, hypot(xA1(:,1), xA1(:,2)), 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', iA1, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax21, tA2*1e3, hypot(xA2(:,1), xA2(:,2)), 'k-.', 'LineWidth', 1.2, 'Marker', '^', 'MarkerIndices', iA2, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
xlim(ax21, [0 250]); ylim(ax21, [0 17]);
ylabel(ax21, '相电流幅值 I_s (A)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax21, '(a) 实验A (编码器零位偏移): 100 ms 突加 2 N\cdotm, 60^\circ 偏移使相电流翻倍 (5.40 A)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
lg21 = legend(ax21, {'0^\circ 正常 (2.70 A)', '30^\circ 偏移 (3.12 A)', '60^\circ 偏移 (5.40 A)'}, ...
    'Location', 'northeast', 'NumColumns', 3, 'FontName', 'SimSun', 'FontSize', 8.0, 'EdgeColor', 'k');
lg21.Color = 'w';

% (b) Exp B
ax22 = subplot(3,1,2);
set(ax22, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax22, 'on'); grid(ax22, 'on');
plot(ax22, tB0*1e3, rpm(xB0(:,3)), 'k--', 'LineWidth', 1.1, 'Marker', 's', 'MarkerIndices', iB0, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax22, tB1*1e3, rpm(xB1(:,3)), 'k-',  'LineWidth', 1.4);
yline(ax22, 2500, 'k:', 'LineWidth', 0.9);
xlim(ax22, [0 150]); ylim(ax22, [0 2800]);
ylabel(ax22, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax22, '(b) 实验B (超基速 2500 r/min): i_d^*=0 撞电压墙停在 2274 r/min vs i_d^*=-10 A 弱磁破壁', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
lg22 = legend(ax22, {'i_d^*=0 A (撞墙 2274 r/min)', 'i_d^*=-10 A 弱磁 (锁定 2501 r/min)'}, ...
    'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg22.Color = 'w';

% (c) Exp C
ax23 = subplot(3,1,3);
set(ax23, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax23, 'on'); grid(ax23, 'on');
plot(ax23, tC0*1e3, rpm(xC0(:,3)), 'k--', 'LineWidth', 1.1, 'Marker', 'd', 'MarkerIndices', iC0, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax23, tC1*1e3, rpm(xC1(:,3)), 'k-',  'LineWidth', 1.4);
yline(ax23, -1000, 'k:', 'LineWidth', 0.9);
xlim(ax23, [0 350]); ylim(ax23, [-1350 1300]);
xlabel(ax23, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax23, '转速 n (r/min)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax23, '(c) 实验C (满速反转 +1000 -> -1000 r/min): 直接阶跃 (超调 19.7%) vs 40 ms 斜坡 (13.4%)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
lg23 = legend(ax23, {'直接阶跃反转 (超调 19.7%)', '40 ms 斜坡规划 (超调 13.4%)'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg23.Color = 'w';

exportgraphics(f2, fullfile(out_dir, 'L12_Extra_FOC_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f2);
fprintf('Exported L12 B&W vector PDFs successfully!\n');

function dx = foc_l4_bw(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kpd, Kid, Kpq, Kiq, Kpw, Kiw, Kb, Imax, Umax, err_deg, id_cmd, mode)
    id_r = x(1); iq_r = x(2); wm = x(3); int_s = x(4); int_d = x(5); int_q = x(6);
    we = pn * wm; dth = err_deg * pi / 180;
    if strcmp(mode, 'A'), n_ref = 1000*(t>=0.01); TL = 2.0*(t>=0.10);
    elseif strcmp(mode, 'B'), n_ref = 2500*(t>=0.01); TL = 0;
    elseif strcmp(mode, 'C_step'), n_ref = 1000*(t>=0.01) - 2000*(t>=0.15); TL = 2.0*(t>=0.08);
    else
        if t < 0.01, n_ref = 0;
        elseif t < 0.15, n_ref = 1000;
        elseif t < 0.19, n_ref = 1000 - 2000*(t-0.15)/0.04;
        else, n_ref = -1000;
        end
        TL = 2.0*(t>=0.08);
    end
    wm_ref = n_ref * pi / 30;
    id_m =  id_r*cos(dth) + iq_r*sin(dth);
    iq_m = -id_r*sin(dth) + iq_r*cos(dth);
    ew = wm_ref - wm;
    iq_raw = Kpw*ew + int_s;
    iq_ref = max(-Imax, min(Imax, iq_raw));
    dint_s = Kiw*ew + Kb*(iq_ref - iq_raw);
    ed = id_cmd - id_m; eq = iq_ref - iq_m;
    ud_c = Kpd*ed + int_d - we*Lq*iq_m;
    uq_c = Kpq*eq + int_q + we*(Ld*id_m + psi_f);
    umag = hypot(ud_c, uq_c);
    if umag > Umax, sc = Umax/umag; ud_c = ud_c*sc; uq_c = uq_c*sc; end
    dint_d = Kid*ed; if (umag > Umax && ed*ud_c > 0), dint_d = 0; end
    dint_q = Kiq*eq; if (umag > Umax && eq*uq_c > 0), dint_q = 0; end
    ud_r = ud_c*cos(dth) - uq_c*sin(dth);
    uq_r = ud_c*sin(dth) + uq_c*cos(dth);
    did_r = (ud_r - Rs*id_r + we*Lq*iq_r) / Ld;
    diq_r = (uq_r - Rs*iq_r - we*(Ld*id_r + psi_f)) / Lq;
    dwm   = (Kt*iq_r - TL - B*wm) / J;
    dx = [did_r; diq_r; dwm; dint_s; dint_d; dint_q];
end
