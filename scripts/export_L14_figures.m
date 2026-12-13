%% Export Lesson 14 Pure Monochrome B&W Vector PDF Figures
% 1. L14_SVPWM_Hexagon_7Seg_BW.pdf: Left = Space Hexagon + SVPWM/SPWM Circles; Right = 100us 7-Segment Zoom
% 2. L14_SVPWM_vs_SPWM_BW.pdf: 3-panel 175.0 V Showdown (Saddle Wave vs SPWM, ua, ia)

pmsm_params;
out_dir = fullfile(pwd, 'reports', 'figures');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% ===== Figure 1: Space Vector Hexagon + 7-Segment Symmetrical Switching Zoom =====
f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 7.2]);

% Left: Hexagon & Circles
ax1 = subplot(1,2,1);
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax1, 'on'); grid(ax1, 'on'); axis(ax1, 'equal');

R_hex  = 2*Udc/3;      % 207.33 V
R_sv   = Udc/sqrt(3);  % 179.56 V
R_sp   = Udc/2;        % 155.50 V
ang6   = (0:6)*pi/3;
th_c   = linspace(0, 2*pi, 361);

plot(ax1, R_hex*cos(ang6), R_hex*sin(ang6), 'k-', 'LineWidth', 1.3);
plot(ax1, R_sv*cos(th_c),  R_sv*sin(th_c),  'k--', 'LineWidth', 1.2);
plot(ax1, R_sp*cos(th_c),  R_sp*sin(th_c),  'k:',  'LineWidth', 1.2);

% Draw 6 active vectors from origin
labels = {'V_1(100)','V_2(110)','V_3(010)','V_4(011)','V_5(001)','V_6(101)'};
for k = 1:6
    ak = (k-1)*pi/3;
    plot(ax1, [0 R_hex*cos(ak)], [0 R_hex*sin(ak)], 'k-', 'LineWidth', 0.8);
    text(ax1, 1.15*R_hex*cos(ak), 1.13*R_hex*sin(ak), labels{k}, ...
        'FontName', 'Times New Roman', 'FontSize', 7.5, 'HorizontalAlignment', 'center', 'Color', 'k');
end
xlim(ax1, [-320 320]); ylim(ax1, [-275 275]);
xlabel(ax1, 'u_\alpha (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
ylabel(ax1, 'u_\beta (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax1, '(a) 空间正六边形与内切圆 (+15.47%)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
lg1 = legend(ax1, {'六边形(207.3V)', 'SVPWM(179.6V)', 'SPWM(155.5V)'}, ...
    'Location', 'southoutside', 'NumColumns', 2, 'FontName', 'SimSun', 'FontSize', 7.5, 'EdgeColor', 'k');
lg1.Color = 'w';

% Right: 1 PWM period (100 us) 7-segment symmetrical switching in Sector I (theta = 25 deg, U=160V)
ax2 = subplot(1,2,2);
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax2, 'on'); grid(ax2, 'on');

Tpwm = 100; % us
tt = linspace(0, Tpwm, 1001);
tri = 2*abs(tt/Tpwm - 0.5)*2 - 1; % starts at +1 -> -1 -> +1 (or -1 -> +1 -> -1)
tri = 1 - 4*abs(tt/Tpwm - 0.5);   % -1 at 0, +1 at 50us, -1 at 100us -> 000 at middle? Wait:
% With carrier -1 at 0 -> +1 at 50 -> -1 at 100: when m >= tri -> 1 at 0 (111) and 0 at 50 (000)
% Flip carrier so 000 is at 0 & 100us, 111 is at 50us (classic 7-seg 000-100-110-111-110-100-000):
tri_c = 4*abs(tt/Tpwm - 0.5) - 1; % +1 at 0, -1 at 50us, +1 at 100us
ual = 160*cosd(25); ube = 160*sind(25);
ua_r = ual; ub_r = -0.5*ual + sqrt(3)/2*ube; uc_r = -0.5*ual - sqrt(3)/2*ube;
uzs  = -0.5*(max([ua_r ub_r uc_r]) + min([ua_r ub_r uc_r]));
ma = (ua_r+uzs)/(Udc/2); mb = (ub_r+uzs)/(Udc/2); mc = (uc_r+uzs)/(Udc/2);
Sa = double(ma >= tri_c); Sb = double(mb >= tri_c); Sc = double(mc >= tri_c);

plot(ax2, tt, Sa + 2.6, 'k-', 'LineWidth', 1.3);
plot(ax2, tt, Sb + 1.3, 'k-', 'LineWidth', 1.3);
plot(ax2, tt, Sc + 0.0, 'k-', 'LineWidth', 1.3);
yticks(ax2, [0.5 1.8 3.1]); yticklabels(ax2, {'S_c', 'S_b', 'S_a'});
xlim(ax2, [0 100]); ylim(ax2, [-0.3 4.1]);
xlabel(ax2, '单周期时间 t (\mus)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax2, '(b) 第 I 扇区七段式对称发波 (100 \mus)', 'FontName', 'SimSun', 'FontSize', 9.2, 'Color', 'k');
text(ax2, 50, 3.85, '000 \rightarrow 100 \rightarrow 110 \rightarrow 111 \rightarrow 110 \rightarrow 100 \rightarrow 000', ...
    'FontName', 'Times New Roman', 'FontSize', 7.3, 'HorizontalAlignment', 'center', 'Color', 'k');

exportgraphics(f1, fullfile(out_dir, 'L14_SVPWM_Hexagon_7Seg_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f1);

%% ===== Figure 2: 175.0 V Showdown (SVPWM Simulink vs SPWM) =====
sim14 = sim('L14_SVPWM_Modulator_M07', 'ReturnWorkspaceOutputs', 'on');
t_sv  = sim14.tout * 1e3; % ms
m_sad = sim14.yout{1}.Values.Data;
ua_sv = sim14.yout{2}.Values.Data;
ia_sv = sim14.yout{3}.Values.Data(:, 1);

dt = 1e-6; t_sp = (0:dt:0.04)'; Np = length(t_sp); w1 = 2*pi*50; Tsw = 1e-4;
tri = 4*abs(mod(t_sp, Tsw)/Tsw - 0.5) - 1;
m_sp_a = (175*sin(w1*t_sp)) / (Udc/2);
m_sp_b = (175*sin(w1*t_sp - 2*pi/3)) / (Udc/2);
m_sp_c = (175*sin(w1*t_sp + 2*pi/3)) / (Udc/2);
ua_sp = (Udc/3)*(2*double(m_sp_a>=tri) - double(m_sp_b>=tri) - double(m_sp_c>=tri));
ia_sp = zeros(Np,1); a_e = exp(-Rs*dt/Ld); b_e = (1 - a_e)/Rs;
for k = 1:Np-1, ia_sp(k+1) = a_e*ia_sp(k) + b_e*ua_sp(k); end

ds = 1:5:Np; t_sp_ms = t_sp(ds)*1e3;
idx_sp = round(linspace(length(t_sp_ms)/2, length(t_sp_ms), 16));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 12.6]);

ax21 = subplot(3,1,1);
set(ax21, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax21, 'on'); grid(ax21, 'on');
plot(ax21, t_sp_ms, m_sp_a(ds), 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', idx_sp, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax21, t_sv, m_sad, 'k-', 'LineWidth', 1.4);
yline(ax21, 1, 'k-.', 'LineWidth', 0.8); yline(ax21, -1, 'k-.', 'LineWidth', 0.8);
xlim(ax21, [20 40]); ylim(ax21, [-1.35 1.35]);
ylabel(ax21, '归一化调制波', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax21, '(a) 175 V 指令调制波对比: SPWM 冲出 \pm 1 削顶 vs SVPWM "马鞍波" 稳控 \pm 0.975 内', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg21 = legend(ax21, {'SPWM (峰值 1.125 过调制)', 'SVPWM 马鞍波 (峰值 0.975)', '\pm 1 边界'}, ...
    'Location', 'southwest', 'NumColumns', 2, 'FontName', 'SimSun', 'FontSize', 7.8, 'EdgeColor', 'k');
lg21.Color = 'w';

ax22 = subplot(3,1,2);
set(ax22, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax22, 'on'); grid(ax22, 'on');
plot(ax22, t_sv, ua_sv, 'k-', 'LineWidth', 0.6);
xlim(ax22, [20 40]); ylim(ax22, [-245 245]);
ylabel(ax22, 'u_a (V)', 'FontName', 'Times New Roman', 'FontSize', 9, 'Color', 'k');
title(ax22, '(b) SVPWM + M08 逆变器输出 A 相五电平相电压 (零序分量于中性点自动抵消)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');

ax23 = subplot(3,1,3);
set(ax23, 'FontName', 'Times New Roman', 'FontSize', 9.2, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax23, 'on'); grid(ax23, 'on');
plot(ax23, t_sp_ms, ia_sp(ds), 'k--', 'LineWidth', 1.1, 'Marker', '^', 'MarkerIndices', idx_sp, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax23, t_sv, ia_sv, 'k-', 'LineWidth', 1.4);
xlim(ax23, [20 40]); ylim(ax23, [-55 55]);
xlabel(ax23, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax23, 'A 相电流 i_a (A)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
title(ax23, '(c) 175 V 实测电流对决: SVPWM 基波 44.72 A (THD 0.30%) vs SPWM 缩水 42.62 A (THD 0.83%)', 'FontName', 'SimSun', 'FontSize', 9, 'Color', 'k');
lg23 = legend(ax23, {'SPWM 过调制 (THD 0.83%)', 'SVPWM 线性区 (THD 0.30%)'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg23.Color = 'w';

exportgraphics(f2, fullfile(out_dir, 'L14_SVPWM_vs_SPWM_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f2);
fprintf('Exported L14 B&W vector PDFs successfully!\n');
