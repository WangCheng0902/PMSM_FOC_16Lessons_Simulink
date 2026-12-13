%% 第 8 课拓展实验: 三相永磁同步电机两大经典“现场名场面”
% 实验 A: 固定 50 Hz 市电直接硬接静止 PMSM -> 亲眼见证“无法自启动、原地剧烈颤抖过流”
% 实验 B: B/C 两相功率线接反 (相序反了但编码器方向未改) -> 亲眼见证“失步振荡与锁死”

pmsm_params;

% 完整三相 PMSM 微分方程: 状态 x = [id; iq; omega_m; theta_e]
% 输入为真实三相电压函数 uabc_fn(t, theta_e) -> [ua; ub; uc]
function dxdt = pmsm_3ph_ode(t, x, uabc_fn, TL, Rs, Ld, Lq, pn, psi_f, J, B)
    id = x(1); iq = x(2); wm = x(3); th = x(4);
    uabc = uabc_fn(t, th);
    % Clarke (2/3 等幅值)
    ualpha = (2/3)*(uabc(1) - 0.5*uabc(2) - 0.5*uabc(3));
    ubeta  = (sqrt(3)/3)*(uabc(2) - uabc(3));
    % Park (d 轴对齐 A 轴)
    ud =  ualpha*cos(th) + ubeta*sin(th);
    uq = -ualpha*sin(th) + ubeta*cos(th);
    we = pn * wm;
    did = (ud - Rs*id + we*Lq*iq) / Ld;
    diq = (uq - Rs*iq - we*(Ld*id + psi_f)) / Lq;
    Te  = 1.5*pn*(psi_f*iq + (Ld - Lq)*id*iq);
    dwm = (Te - TL - B*wm) / J;
    dxdt = [did; diq; dwm; we];
end

opts = odeset('MaxStep', 1e-4, 'RelTol', 1e-6);

%% 实验 A: 固定 50 Hz 三相正弦电压 (幅值 60 V) 直接启动带正常负载惯量 (J=0.005) 的静止 PMSM
u_50hz = @(t, th) 60 * [cos(2*pi*50*t); cos(2*pi*50*t - 2*pi/3); cos(2*pi*50*t + 2*pi/3)];
[tA, xA] = ode45(@(t,x) pmsm_3ph_ode(t, x, u_50hz, 0, Rs, Ld, Lq, pn, psi_f, 0.005, B), [0 0.12], [0;0;0;0], opts);
nA  = xA(:,3)*30/pi;
iaA = xA(:,1).*cos(xA(:,4)) - xA(:,2).*sin(xA(:,4));

%% 实验 B: 自同步供电但 B/C 两相功率线接反 (相序反转, 编码器方向未改)
u_swapBC = @(t, th) [ ...
    -60*sin(th); ...
    -0.5*(-60*sin(th)) - (sqrt(3)/2)*(60*cos(th)); ... % 原本是 uc, 误接到 B 相
    -0.5*(-60*sin(th)) + (sqrt(3)/2)*(60*cos(th))  ... % 原本是 ub, 误接到 C 相
];
[tB, xB] = ode45(@(t,x) pmsm_3ph_ode(t, x, u_swapBC, 0, Rs, Ld, Lq, pn, psi_f, J, B), [0 0.12], [0;0;0;0], opts);
nB  = xB(:,3)*30/pi;
iaB = xB(:,1).*cos(xB(:,4)) - xB(:,2).*sin(xB(:,4));

fprintf('=== 第 8 课三相拓展实验定量结果 ===\n');
fprintf('[实验A 固定50Hz直启] 转速在 [%.1f, %.1f] rpm 原地剧烈抖动(无法启动!), A相持续过流峰值 %.2f A!\n', ...
    min(nA), max(nA), max(abs(iaA)));
fprintf('[实验B B/C相线接反] 转速在 [%.1f, %.1f] rpm 失步震荡锁死, A相过流峰值 %.2f A!\n', ...
    min(nB), max(nB), max(abs(iaB)));

%% 绘制 2x2 对比图
fig = figure('Name', 'L08 三相拓展实验: 50Hz市电直启失败 vs B/C相序接反事故', 'Color', 'w', 'Position', [80 60 980 620]);

subplot(2,2,1);
plot(tA*1e3, nA, 'b-', 'LineWidth', 1.6); yline(0, 'k:');
ylabel('转速 n [rpm]'); title('实验A: 固定50Hz直启 — 转速原地颤抖无法启动!'); grid on;

subplot(2,2,2);
plot(tA*1e3, iaA, 'r-', 'LineWidth', 1.5); yline(0, 'k:');
ylabel('A相电流 i_a [A]'); title(sprintf('实验A: 持续堵转过流 (峰值 %.1f A)', max(abs(iaA)))); grid on;

subplot(2,2,3);
plot(tB*1e3, nB, 'b-', 'LineWidth', 1.6); yline(0, 'k:');
xlabel('时间 t [ms]'); ylabel('转速 n [rpm]');
title('实验B: B/C相线接反 — 失步震荡彻底锁死!'); grid on;

subplot(2,2,4);
plot(tB*1e3, iaB, 'r-', 'LineWidth', 1.5); yline(0, 'k:');
xlabel('时间 t [ms]'); ylabel('A相电流 i_a [A]');
title(sprintf('实验B: 相序接反导致剧烈过流 (峰值 %.1f A)', max(abs(iaB)))); grid on;
