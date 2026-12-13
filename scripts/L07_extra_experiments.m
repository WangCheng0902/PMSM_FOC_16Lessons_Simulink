%% 第 7 课拓展实验: 机电耦合模型三大经典物理现象演示
% 实验 A: 主动短路发电制动 (uq: 60V -> 0V, 对比机械自由滑行)
% 实验 B: 大惯量负载冲击 (J = 0.001 vs 0.005 kg*m^2)
% 实验 C: 弱磁扩速初体验 (保持 uq = 60V 不变, 对比 ud = 0V vs ud = -30V)

pmsm_params;

% 完整机电耦合微分方程 (与 L07_PMSM_Full_Plant_Level3.slx 严格一致)
pmsm_ode = @(t, x, ud_fn, uq_fn, TL_fn, J_val) [ ...
    (ud_fn(t) - Rs*x(1) + pn*x(3)*Lq*x(2)) / Ld; ...
    (uq_fn(t) - Rs*x(2) - pn*x(3)*(Ld*x(1) + psi_f)) / Lq; ...
    (1.5*pn*(psi_f*x(2) + (Ld-Lq)*x(1)*x(2)) - TL_fn(t) - B*x(3)) / J_val ...
];
opts = odeset('MaxStep', 1e-4, 'RelTol', 1e-6);

%% 实验 A: 主动短路发电制动 (t=0.25s 时 uq 从 60V 突降为 0V)
[tA, xA] = ode45(@(t,x) pmsm_ode(t, x, @(t)0, @(t)60*(t<0.25), @(t)0, J), [0 0.5], [0;0;0], opts);
nA = xA(:,3)*30/pi;  iqA = xA(:,2);  TeA = Kt*iqA;
% 对比: 如果 t=0.25s 直接断电(i=0 自由滑行), 转速按 exp(-(t-0.25)/tau_m) 衰减
idxA0 = find(tA >= 0.25, 1);
nA_coast = nA;
nA_coast(idxA0:end) = nA(idxA0) * exp(-(tA(idxA0:end)-0.25)/(J/B));

%% 实验 B: 转动惯量对比 (J=0.001 vs J=0.005, 同为 ud=0, uq=60V 空载启动)
[tB1, xB1] = ode45(@(t,x) pmsm_ode(t, x, @(t)0, @(t)60, @(t)0, 0.001), [0 0.3], [0;0;0], opts);
[tB2, xB2] = ode45(@(t,x) pmsm_ode(t, x, @(t)0, @(t)60, @(t)0, 0.005), [0 0.3], [0;0;0], opts);

%% 实验 C: 弱磁扩速初体验 (保持 uq=60V 不变, t=0.25s 施加 ud=-30V)
[tC, xC] = ode45(@(t,x) pmsm_ode(t, x, @(t)-30*(t>=0.25), @(t)60, @(t)0, J), [0 0.5], [0;0;0], opts);
nC = xC(:,3)*30/pi;  idC = xC(:,1);

fprintf('=== 第 7 课三大拓展实验定量结果 ===\n');
fprintf('[实验A 主动短路发电制动] 制动前 n=%.1f rpm -> 制动负电流峰值 iq=%.2f A, 仅 %.1f ms 即刹至 <50 rpm!\n', ...
    nA(idxA0), min(iqA), (tA(find(tA>0.25 & nA<50, 1)) - 0.25)*1e3);
fprintf('[实验B 大惯量启动冲击] J=0.001 时 iq 峰值=%.2f A; J=0.005(5倍惯量) 时 iq 峰值=%.2f A (更高且持续更久!)\n', ...
    max(xB1(:,2)), max(xB2(:,2)));
fprintf('[实验C 弱磁扩速体验] 保持 uq=60V 不变: ud=0V 时 n=%.1f rpm (id=%.2f A) -> ud=-30V 时 n=%.1f rpm (id=%.2f A, 提速 +%.1f%%!)\n', ...
    nC(find(tC>=0.249,1)), idC(find(tC>=0.249,1)), nC(end), idC(end), (nC(end)-nC(find(tC>=0.249,1)))/nC(find(tC>=0.249,1))*100);

%% 绘制 3x2 对比图 (屏幕彩色直观版)
fig = figure('Name', 'L07 拓展实验: 发电制动 / 大惯量冲击 / 弱磁扩速', 'Color', 'w', 'Position', [60 40 1050 680]);

subplot(3,2,1);
plot(tA*1e3, nA, 'b-', 'LineWidth', 1.8); hold on;
plot(tA*1e3, nA_coast, 'k--', 'LineWidth', 1.4);
xline(250, 'r:');
ylabel('转速 [rpm]'); title('实验A: 主动短路发电制动 vs 自由滑行');
legend('短路发电急刹 (u_q\rightarrow0)', '断电自由滑行', 'Location', 'northeast'); grid on;

subplot(3,2,2);
plot(tA*1e3, iqA, 'r-', 'LineWidth', 1.8); hold on;
xline(250, 'r:'); yline(0, 'k:');
ylabel('电流 i_q [A]'); title('实验A: 发电制动负向大电流 (能量回馈/耗散)'); grid on;

subplot(3,2,3);
plot(tB1*1e3, xB1(:,3)*30/pi, 'b-', 'LineWidth', 1.8); hold on;
plot(tB2*1e3, xB2(:,3)*30/pi, 'r--', 'LineWidth', 1.8);
ylabel('转速 [rpm]'); title('实验B: 转动惯量对加速过程的影响');
legend('J = 0.001 (小惯量)', 'J = 0.005 (5倍大惯量)', 'Location', 'southeast'); grid on;

subplot(3,2,4);
plot(tB1*1e3, xB1(:,2), 'b-', 'LineWidth', 1.8); hold on;
plot(tB2*1e3, xB2(:,2), 'r--', 'LineWidth', 1.8);
ylabel('电流 i_q [A]'); title('实验B: 大惯量导致启动电流更大、持续更久!');
legend('J = 0.001', 'J = 0.005', 'Location', 'northeast'); grid on;

subplot(3,2,5);
plot(tC*1e3, nC, 'b-', 'LineWidth', 1.8); hold on;
xline(250, 'r:');
xlabel('时间 t [ms]'); ylabel('转速 [rpm]');
title('实验C: 保持 u_q=60V 不变, 加 u_d=-30V 居然提速了!'); grid on;

subplot(3,2,6);
plot(tC*1e3, idC, 'm-', 'LineWidth', 1.8); hold on;
xline(250, 'r:'); yline(0, 'k:');
xlabel('时间 t [ms]'); ylabel('直轴电流 i_d [A]');
title('实验C: 负向 i_d 削弱永磁磁链 (弱磁扩速原理)'); grid on;
