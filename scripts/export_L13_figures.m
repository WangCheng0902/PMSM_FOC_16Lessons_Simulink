%% Export Lesson 13 Pure Monochrome B&W Vector PDF Figures
% 1. L13_Inverter_Main_BW.pdf: 4-panel Simulink L13_ThreePhase_Inverter_M08 waveforms
% 2. L13_Extra_Inverter_BW.pdf: 2-panel Extra Exp A (2kHz vs 10kHz) & Exp B (3us Dead-Time)

pmsm_params;
out_dir = fullfile(pwd, 'reports', 'figures');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% ===== Figure 1: Main Simulink Simulation (L13_ThreePhase_Inverter_M08.slx) =====
sim13 = sim('L13_ThreePhase_Inverter_M08', 'ReturnWorkspaceOutputs', 'on');
t    = sim13.tout * 1e3; % ms
ua   = sim13.yout{1}.Values.Data;
uab  = sim13.yout{2}.Values.Data;
uNo  = sim13.yout{3}.Values.Data;
iabc = sim13.yout{4}.Values.Data;

f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 1.5 16.0 15.0]);

% (a) uab
ax1 = subplot(4,1,1);
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax1, 'on'); grid(ax1, 'on');
plot(ax1, t, uab, 'k-', 'LineWidth', 0.6);
xlim(ax1, [20 40]); ylim(ax1, [-355 355]);
ylabel(ax1, 'u_{ab} (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax1, '(a) 逆变器输出线电压 u_{ab}: \pm 311 V 双极性 10 kHz PWM 脉冲群', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');

% (b) ua
ax2 = subplot(4,1,2);
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax2, 'on'); grid(ax2, 'on');
plot(ax2, t, ua, 'k-', 'LineWidth', 0.6);
xlim(ax2, [20 40]); ylim(ax2, [-245 245]);
ylabel(ax2, 'u_a (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax2, '(b) 电机 A 相相电压 u_a: 0, \pm 103.7 V, \pm 207.3 V 五电平阶梯脉冲', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');

% (c) uNo zoom 24~26 ms
ax3 = subplot(4,1,3);
set(ax3, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax3, 'on'); grid(ax3, 'on');
plot(ax3, t, uNo, 'k-', 'LineWidth', 0.9);
xlim(ax3, [24 26]); ylim(ax3, [-25 345]);
ylabel(ax3, 'u_{No} (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax3, '(c) 中性点共模电压 u_{No} 局部放大 (24~26 ms): 0 / 103.7 / 207.3 / 311 V 四电平跳变', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');

% (d) RL filtered i_abc
ax4 = subplot(4,1,4);
set(ax4, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax4, 'on'); grid(ax4, 'on');
plot(ax4, t, iabc(:,1), 'k-',  'LineWidth', 1.3);
plot(ax4, t, iabc(:,2), 'k--', 'LineWidth', 1.0);
plot(ax4, t, iabc(:,3), 'k:',  'LineWidth', 1.0);
xlim(ax4, [0 40]); ylim(ax4, [-42 42]);
xlabel(ax4, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax4, 'i_{abc} (A)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax4, '(d) 定子 RL 绕组自然滤波后的三相电流: 50 Hz 基波 33.68 A, 开关纹波 THD 仅 0.36%', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg4 = legend(ax4, {'i_a', 'i_b', 'i_c'}, 'Location', 'northeast', 'NumColumns', 3, 'FontName', 'Times New Roman', 'FontSize', 8.2, 'EdgeColor', 'k');
lg4.Color = 'w';

exportgraphics(f1, fullfile(out_dir, 'L13_Inverter_Main_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f1);

%% ===== Figure 2: Extra Exp A (2kHz vs 10kHz) & Exp B (3us Dead-Time) =====
dt = 5e-7; t2 = (0:dt:0.04)'; N = length(t2);
m = 0.85; w1 = 2*pi*50;
va_ref = m*sin(w1*t2); vb_ref = m*sin(w1*t2 - 2*pi/3); vc_ref = m*sin(w1*t2 + 2*pi/3);
a_exp = exp(-Rs*dt/Ld); b_exp = (1 - a_exp)/Rs;

% Exp A: 2kHz vs 10kHz
ia_2k = zeros(N,1); ia_10k = zeros(N,1);
for kk = 1:2
    fsw = [2000, 10000]; Tsw = 1/fsw(kk);
    tri = 4*abs(mod(t2, Tsw)/Tsw - 0.5) - 1;
    ua_k = (Udc/3)*(2*double(va_ref>=tri) - double(vb_ref>=tri) - double(vc_ref>=tri));
    y = zeros(N,1);
    for n = 1:N-1, y(n+1) = a_exp*y(n) + b_exp*ua_k(n); end
    if kk==1, ia_2k = y; else, ia_10k = y; end
end

% Exp B: m=0.12, 10kHz, Td=0 vs 3us
m_low = 0.12; Tsw = 1e-4; Td = 3e-6; dstep = round(Td/dt);
tri = 4*abs(mod(t2, Tsw)/Tsw - 0.5) - 1;
Sa0 = double(m_low*sin(w1*t2) >= tri);
Sb0 = double(m_low*sin(w1*t2 - 2*pi/3) >= tri);
Sc0 = double(m_low*sin(w1*t2 + 2*pi/3) >= tri);
ua_id = (Udc/3)*(2*Sa0 - Sb0 - Sc0);
ia_nodt = zeros(N,1);
for n = 1:N-1, ia_nodt(n+1) = a_exp*ia_nodt(n) + b_exp*ua_id(n); end

Sa_up = [zeros(dstep,1); Sa0(1:end-dstep)] & Sa0;
Sa_dn = [zeros(dstep,1); (~Sa0(1:end-dstep))] & (~Sa0);
Sb_up = [zeros(dstep,1); Sb0(1:end-dstep)] & Sb0;
Sb_dn = [zeros(dstep,1); (~Sb0(1:end-dstep))] & (~Sb0);
Sc_up = [zeros(dstep,1); Sc0(1:end-dstep)] & Sc0;
Sc_dn = [zeros(dstep,1); (~Sc0(1:end-dstep))] & (~Sc0);

ia_dt = zeros(N,1); ib_dt = zeros(N,1); ic_dt = zeros(N,1);
for n = 1:N-1
    if Sa_up(n), uao = Udc; elseif Sa_dn(n), uao = 0; else, uao = (ia_dt(n)<=0)*Udc; end
    if Sb_up(n), ubo = Udc; elseif Sb_dn(n), ubo = 0; else, ubo = (ib_dt(n)<=0)*Udc; end
    if Sc_up(n), uco = Udc; elseif Sc_dn(n), uco = 0; else, uco = (ic_dt(n)<=0)*Udc; end
    uNo_n = (uao + ubo + uco)/3;
    ia_dt(n+1) = a_exp*ia_dt(n) + b_exp*(uao - uNo_n);
    ib_dt(n+1) = a_exp*ib_dt(n) + b_exp*(ubo - uNo_n);
    ic_dt(n+1) = a_exp*ic_dt(n) + b_exp*(uco - uNo_n);
end

% Decimate slightly for clean fast vector PDF while preserving every ripple peak
ds = 1:4:N; t2_ms = t2(ds)*1e3;
idx_m = round(linspace(length(t2_ms)/2, length(t2_ms), 16));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 10.6]);

ax21 = subplot(2,1,1);
set(ax21, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax21, 'on'); grid(ax21, 'on');
plot(ax21, t2_ms, ia_2k(ds),  'k--', 'LineWidth', 0.9);
plot(ax21, t2_ms, ia_10k(ds), 'k-',  'LineWidth', 1.4);
xlim(ax21, [20 40]); ylim(ax21, [-42 42]);
ylabel(ax21, 'A 相电流 i_a (A)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
title(ax21, '(a) 实验A (开关频率对比): 2 kHz 锯齿纹波 2.26 A (THD 1.81%) vs 10 kHz 仅 0.49 A (THD 0.37%)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
lg21 = legend(ax21, {'f_{sw} = 2 kHz (粗锯齿纹波)', 'f_{sw} = 10 kHz (平滑正弦)'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.3, 'EdgeColor', 'k');
lg21.Color = 'w';

ax22 = subplot(2,1,2);
set(ax22, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax22, 'on'); grid(ax22, 'on');
plot(ax22, t2_ms, ia_nodt(ds), 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', idx_m, 'MarkerSize', 3.5, 'MarkerFaceColor', 'w');
plot(ax22, t2_ms, ia_dt(ds),   'k-',  'LineWidth', 1.5);
xlim(ax22, [20 40]); ylim(ax22, [-6.0 6.2]);
xlabel(ax22, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax22, '低速 i_a (A)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
title(ax22, '(b) 实验B (3 \mus 硬件死区, m=0.12): 基波暴跌 61.4%, 过零处出现典型"平顶钳位" (THD 11.53%)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
lg22 = legend(ax22, {'无死区理想波形 (THD 0.94%)', '3 \mus 硬件死区 (THD 11.53%)'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.3, 'EdgeColor', 'k');
lg22.Color = 'w';

exportgraphics(f2, fullfile(out_dir, 'L13_Extra_Inverter_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f2);
fprintf('Exported L13 B&W vector PDFs successfully!\n');
