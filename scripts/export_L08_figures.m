pmsm_params;
outDir = fullfile(pwd, 'reports', 'figures');

%% 图 1: 第 8 课完整三相 PMSM 主仿真 4 联纯黑白矢量图
out8 = sim('L08_PMSM_ThreePhase_Plant');
t8   = out8.tout;
uabc = out8.yout.getElement(1).Values.Data;
iabc = out8.yout.getElement(2).Values.Data;
n8   = out8.yout.getElement(5).Values.Data;

f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 15.6 16.5]);
tiledlayout(f1, 4, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

ax1 = nexttile;
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8);
hold(ax1, 'on');
plot(t8*1e3, uabc(:,1), 'k-', 'LineWidth', 0.9);
xline(250, 'k--', 'LineWidth', 0.9);
text(125, 72, '空载 f_e = 51.48 Hz (波密)', 'HorizontalAlignment','center','FontName','SimSun','FontSize',8.2);
text(375, 72, '带载 f_e = 43.97 Hz (波疏)', 'HorizontalAlignment','center','FontName','SimSun','FontSize',8.2);
ylim([-75 88]); xlim([0 500]);
ylabel('A相电压 / V', 'FontName', 'SimSun', 'FontSize', 9);
title('(a) 输入 A 相端电压 u_a(t) (幅值恒定 60 V, 随转速自适应变频)', 'FontName', 'SimSun', 'FontSize', 9.5, 'FontWeight', 'normal');

ax2 = nexttile;
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8);
hold(ax2, 'on');
plot(t8*1e3, iabc(:,1), 'k-', 'LineWidth', 0.9);
xline(250, 'k--', 'LineWidth', 0.9);
text(135, 4.2, '空载幅值 0.853 A', 'HorizontalAlignment','center','FontName','SimSun','FontSize',8.2);
text(375, 6.2, '带载幅值 3.139 A (增粗 3.7 倍)', 'HorizontalAlignment','center','FontName','SimSun','FontSize',8.2);
ylim([-11 10.5]); xlim([0 500]);
ylabel('A相电流 / A', 'FontName', 'SimSun', 'FontSize', 9);
title('(b) 输出 A 相定子电流 i_a(t) (启动冲击 -> 空载细波 -> 带载粗波)', 'FontName', 'SimSun', 'FontSize', 9.5, 'FontWeight', 'normal');

ax3 = nexttile;
set(ax3, 'FontName', 'Times New Roman', 'FontSize', 9, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8);
hold(ax3, 'on');
mk3 = round(linspace(1, length(t8), 16));
plot(t8*1e3, n8, 'k-', 'LineWidth', 1.3);
plot(t8(mk3)*1e3, n8(mk3), 'ko', 'MarkerFaceColor','w', 'MarkerSize', 4.0, 'LineWidth', 0.8);
xline(250, 'k--', 'LineWidth', 0.9);
text(140, 845, '772.2 r/min', 'HorizontalAlignment','center','FontName','Times New Roman','FontSize',8.5);
text(380, 560, '659.6 r/min (与 L07 偏差 2.27e-13)', 'HorizontalAlignment','center','FontName','SimSun','FontSize',8.2);
ylim([-40 940]); xlim([0 500]);
ylabel('转速 / (r\cdotmin^{-1})', 'FontName', 'SimSun', 'FontSize', 9);
title('(c) 机械转速响应 n(t) (与第 7 课 Level 3 无损重合)', 'FontName', 'SimSun', 'FontSize', 9.5, 'FontWeight', 'normal');

ax4 = nexttile;
set(ax4, 'FontName', 'Times New Roman', 'FontSize', 9, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8);
hold(ax4, 'on');
mz = (t8 >= 0.44);
tz = t8(mz)*1e3;
iz = iabc(mz, :);
mkz = round(linspace(1, length(tz), 14));
plot(tz, iz(:,1), 'k-', 'LineWidth', 1.2); plot(tz(mkz), iz(mkz,1), 'ko', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
plot(tz, iz(:,2), 'k--', 'LineWidth', 1.1); plot(tz(mkz), iz(mkz,2), 'ks', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
plot(tz, iz(:,3), 'k-.', 'LineWidth', 1.1); plot(tz(mkz), iz(mkz,3), 'k^', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
h1=plot(nan,nan,'k-o','MarkerFaceColor','w','MarkerSize',3.8,'LineWidth',1.1);
h2=plot(nan,nan,'k--s','MarkerFaceColor','w','MarkerSize',3.8,'LineWidth',1.1);
h3=plot(nan,nan,'k-.^','MarkerFaceColor','w','MarkerSize',3.8,'LineWidth',1.1);
ylim([-3.8 4.8]); xlim([440 500]);
xlabel('时间 t / ms', 'FontName', 'SimSun', 'FontSize', 9);
ylabel('三相电流 / A', 'FontName', 'SimSun', 'FontSize', 9);
legend([h1 h2 h3], {'i_a','i_b','i_c'}, 'Orientation','horizontal','Location','north','Box','on','EdgeColor','k','FontName','Times New Roman','FontSize',8.5);
title('(d) 带载稳态三相电流局部放大 (440 ~ 500 ms, 43.97 Hz, 幅值 3.139 A)', 'FontName', 'SimSun', 'FontSize', 9.5, 'FontWeight', 'normal');

exportgraphics(f1, fullfile(outDir, 'L08_ThreePhase_Main_BW.pdf'), 'ContentType', 'vector');
close(f1);

%% 图 2: 三相两大现场事故拓展实验 2x2 纯黑白矢量图
opts = odeset('MaxStep', 1e-4, 'RelTol', 1e-6);
u_50hz = @(t, th) 60 * [cos(2*pi*50*t); cos(2*pi*50*t - 2*pi/3); cos(2*pi*50*t + 2*pi/3)];
[tA, xA] = ode45(@(t,x) pmsm_3ph_ode_loc(t, x, u_50hz, 0, Rs, Ld, Lq, pn, psi_f, 0.005, B), [0 0.12], [0;0;0;0], opts);
nA  = xA(:,3)*30/pi;
iaA = xA(:,1).*cos(xA(:,4)) - xA(:,2).*sin(xA(:,4));

u_swapBC = @(t, th) [ ...
    -60*sin(th); ...
    -0.5*(-60*sin(th)) - (sqrt(3)/2)*(60*cos(th)); ...
    -0.5*(-60*sin(th)) + (sqrt(3)/2)*(60*cos(th))  ...
];
[tB, xB] = ode45(@(t,x) pmsm_3ph_ode_loc(t, x, u_swapBC, 0, Rs, Ld, Lq, pn, psi_f, J, B), [0 0.12], [0;0;0;0], opts);
nB  = xB(:,3)*30/pi;
iaB = xB(:,1).*cos(xB(:,4)) - xB(:,2).*sin(xB(:,4));

mkA = round(linspace(1, length(tA), 14));
mkB = round(linspace(1, length(tB), 14));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 15.8 11.4]);
tiledlayout(f2, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax = nexttile; set(ax, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8); hold(ax,'on');
plot(tA*1e3, nA, 'k-', 'LineWidth', 1.2); plot(tA(mkA)*1e3, nA(mkA), 'ko', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
yline(0, 'k:', 'LineWidth', 0.7);
ylim([-160 280]); xlim([0 120]); ylabel('转速 / (r\cdotmin^{-1})','FontName','SimSun','FontSize',8.8);
title('(a1) 实验A: 50Hz直启 — 原地颤抖无法启动', 'FontName','SimSun','FontSize',9.2,'FontWeight','normal');

ax = nexttile; set(ax, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8); hold(ax,'on');
plot(tA*1e3, iaA, 'k-', 'LineWidth', 1.1); plot(tA(mkA)*1e3, iaA(mkA), 'k^', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
yline(0, 'k:', 'LineWidth', 0.7);
ylim([-20 21]); xlim([0 120]); ylabel('A相电流 i_a / A','FontName','SimSun','FontSize',8.8);
title('(a2) 实验A: 持续堵转过流 (峰 16.98 A)', 'FontName','SimSun','FontSize',9.2,'FontWeight','normal');

ax = nexttile; set(ax, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8); hold(ax,'on');
plot(tB*1e3, nB, 'k-', 'LineWidth', 1.2); plot(tB(mkB)*1e3, nB(mkB), 'ks', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
yline(0, 'k:', 'LineWidth', 0.7);
ylim([-620 620]); xlim([0 120]); xlabel('时间 t / ms','FontName','SimSun','FontSize',8.8); ylabel('转速 / (r\cdotmin^{-1})','FontName','SimSun','FontSize',8.8);
title('(b1) 实验B: B/C相线接反 — 失步剧烈抽搐', 'FontName','SimSun','FontSize',9.2,'FontWeight','normal');

ax = nexttile; set(ax, 'FontName', 'Times New Roman', 'FontSize', 8.8, 'XColor', 'k', 'YColor', 'k', 'Box', 'on', 'LineWidth', 0.8); hold(ax,'on');
plot(tB*1e3, iaB, 'k-', 'LineWidth', 1.1); plot(tB(mkB)*1e3, iaB(mkB), 'kd', 'MarkerFaceColor','w', 'MarkerSize', 3.8);
yline(0, 'k:', 'LineWidth', 0.7);
ylim([-25 25]); xlim([0 120]); xlabel('时间 t / ms','FontName','SimSun','FontSize',8.8); ylabel('A相电流 i_a / A','FontName','SimSun','FontSize',8.8);
title('(b2) 实验B: 相序接反严重过流 (峰 21.35 A)', 'FontName','SimSun','FontSize',9.2,'FontWeight','normal');

exportgraphics(f2, fullfile(outDir, 'L08_Extra_3Phase_BW.pdf'), 'ContentType', 'vector');
close(f2);
disp('Exported both L08 pure B&W vector figures.');

function dxdt = pmsm_3ph_ode_loc(t, x, uabc_fn, TL, Rs, Ld, Lq, pn, psi_f, J, B)
    id = x(1); iq = x(2); wm = x(3); th = x(4);
    uabc = uabc_fn(t, th);
    ualpha = (2/3)*(uabc(1) - 0.5*uabc(2) - 0.5*uabc(3));
    ubeta  = (sqrt(3)/3)*(uabc(2) - uabc(3));
    ud =  ualpha*cos(th) + ubeta*sin(th);
    uq = -ualpha*sin(th) + ubeta*cos(th);
    we = pn * wm;
    did = (ud - Rs*id + we*Lq*iq) / Ld;
    diq = (uq - Rs*iq - we*(Ld*id + psi_f)) / Lq;
    Te  = 1.5*pn*(psi_f*iq + (Ld - Lq)*id*iq);
    dwm = (Te - TL - B*wm) / J;
    dxdt = [did; diq; dwm; we];
end
