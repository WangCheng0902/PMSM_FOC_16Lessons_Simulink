%% E3 验证脚本: Stateflow 上电状态机与故障注入测试 (基于 L19_STM32G4_Stateflow_Safety.slx)
% 场景 1: 正常上电完整时序 (INIT -> ADC_CALIB -> ROTOR_ALIGN id=3A -> RUN 1000 rpm + 突载 2 N*m)
% 场景 2: 运行中母线过压故障注入 (130 ms 时 Udc 飙升至 410 V -> Stateflow <1 ms 切 FAULT_SAFE 封波)
% 场景 3: 运行中硬件级短路过流注入 (130 ms 时过流冲破 18 A -> 模拟 TIM Break <50 us 直接硬件封波!)

cd(fileparts(mfilename('fullpath')));
pmsm_params_e3_safety;
set_param(0, 'ErrorIfLoadNewModel', 'off');
mdl = 'L19_STM32G4_Stateflow_Safety';
load_system(fullfile(fileparts(pwd), 'models', [mdl '.slx']));

fprintf('\n[1/3] 运行场景 1: 正常上电时序 (INIT -> CALIB -> ALIGN -> RUN)...\n');
si1 = Simulink.SimulationInput(mdl);
si1 = si1.setVariable('fault_ov_time', 10.0);
si1 = si1.setVariable('fault_oc_time', 10.0);
si1 = si1.setModelParameter('StopTime', '0.20');
sim1 = sim(si1);

fprintf('[2/3] 运行场景 2: 130 ms 注入母线过压故障 (Udc = 311 -> 410 V)...\n');
si2 = Simulink.SimulationInput(mdl);
si2 = si2.setVariable('fault_ov_time', 0.130);
si2 = si2.setVariable('fault_ov_val', 410.0);
si2 = si2.setVariable('fault_oc_time', 10.0);
si2 = si2.setModelParameter('StopTime', '0.20');
sim2 = sim(si2);

fprintf('[3/3] 运行场景 3: 130 ms 注入硬件短路过流 (25 A > 18 A TIM Break 阈值)...\n');
si3 = Simulink.SimulationInput(mdl);
si3 = si3.setVariable('fault_ov_time', 10.0);
si3 = si3.setVariable('fault_oc_time', 0.130);
si3 = si3.setVariable('fault_oc_amp', 25.0);
si3 = si3.setModelParameter('StopTime', '0.20');
sim3 = sim(si3);

%% 提取量化验收指标
t1_s = sim1.yout{9}.Values.Time*1e3; st1 = sim1.yout{9}.Values.Data;
t1_i = sim1.yout{3}.Values.Time*1e3; id1 = double(sim1.yout{3}.Values.Data(:,1));
t1_n = sim1.yout{2}.Values.Time*1e3; n1  = double(sim1.yout{2}.Values.Data);

t2_s = sim2.yout{9}.Values.Time*1e3; st2 = sim2.yout{9}.Values.Data;
t2_n = sim2.yout{2}.Values.Time*1e3; n2  = double(sim2.yout{2}.Values.Data);
t2_ia = sim2.yout{4}.Values.Time*1e3; ia2 = double(sim2.yout{4}.Values.Data(:,1));

t3_s = sim3.yout{9}.Values.Time*1e3; st3 = sim3.yout{9}.Values.Data;
t3_n = sim3.yout{2}.Values.Time*1e3; n3  = double(sim3.yout{2}.Values.Data);
t3_ia = sim3.yout{4}.Values.Time*1e3; ia3 = double(sim3.yout{4}.Values.Data(:,1));

% 响应时间计算
idx_ov = find(st2(:,1) == 4, 1); t_ov_resp = t2_s(idx_ov) - 130.0;
idx_hw = find(st3(:,4) > 0.5, 1); t_hw_resp = (t3_s(idx_hw) - 130.0) * 1e3; % us
idx_sw3 = find(st3(:,1) == 4, 1); t_sw3_resp = t3_s(idx_sw3) - 130.0;

fprintf('\n=== E3 (L19 STM32G4 Stateflow 安全监控与硬件封波) 量化验收 ===\n');
fprintf('[场景 1: 正常上电] 预定位段(25~44ms) id均值=%.2f A | 进入RUN后稳态转速=%.1f rpm | fault_code=%d\n', ...
    mean(id1(t1_i>=25 & t1_i<=44)), mean(n1(t1_n>=170 & t1_n<=195)), round(st1(end,3)));
fprintf('[场景 2: 130ms 母线过压 410V] Stateflow切FAULT_SAFE耗时=%.2f ms | fault_code=%d | 封波后160ms电流=%.4f A | 末速=%.1f rpm\n', ...
    t_ov_resp, round(st2(end,3)), max(abs(ia2(t2_ia>=160))), n2(end));
fprintf('[场景 3: 130ms 硬件过流 25A]  TIM Break 硬件封波耗时=%.1f us! | Stateflow锁存耗时=%.2f ms | fault_code=%d | 末速=%.1f rpm\n', ...
    t_hw_resp, t_sw3_resp, round(st3(end,3)), n3(end));

%% 绘图并保存 3x2 对比图
fig_dir = fullfile(fileparts(pwd), 'reports', 'latex', 'figures');
art_dir = 'C:\Users\WangCheng\.gemini\antigravity\brain\67a6b7f9-1f8a-45a3-bc1d-e67d539cc4ac';

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [60 40 1080 680]);

% (a) 场景 1: 状态机跳变 + id 预定位 + 转速起动
subplot(2,2,1); hold on; grid on;
stairs(t1_s, st1(:,1), 'k-', 'LineWidth', 1.5);
plot(t1_i, id1, 'b--', 'LineWidth', 1.2);
xlim([0 100]); ylim([-0.5 4.5]);
yticks(0:4); yticklabels({'0:INIT','1:CALIB','2:ALIGN','3:RUN','4:FAULT'});
xlabel('时间 t / ms'); ylabel('状态 / i_d (A)');
title('(a) 场景 1: 上电四步时序与 3 A 直流预定位');
legend('Stateflow 状态', '直轴电流 i_d (A)', 'Location', 'northwest');

% (b) 三场景转速全貌对比
subplot(2,2,2); hold on; grid on;
plot(t1_n, n1, 'b-',  'LineWidth', 1.4);
plot(t2_n, n2, 'k--', 'LineWidth', 1.4);
plot(t3_n, n3, 'r:',  'LineWidth', 1.5);
xline(130, 'k:', '130 ms 注入故障', 'LabelVerticalAlignment', 'bottom');
xlim([0 200]); xlabel('时间 t / ms'); ylabel('转速 n / (r/min)');
title('(b) 三场景转速对比: 故障封波后安全滑行停机');
legend('场景 1: 正常上电运行', '场景 2: 130 ms 过压保护', '场景 3: 130 ms 硬件过流封波', 'Location', 'southwest');

% (c) 场景 2: 130 ms 母线过压 -> 封波 & 电流归零
subplot(2,2,3); hold on; grid on;
plot(t2_ia, ia2, 'k-', 'LineWidth', 1.1);
stairs(t2_s, st2(:,2)*3, 'r--', 'LineWidth', 1.3);
xline(130, 'k:', 'U_{dc}=410V');
xlim([120 155]); xlabel('时间 t / ms'); ylabel('A 相电流 i_a / A');
title(sprintf('(c) 场景 2: 过压 %.2f ms 切 FAULT\\_SAFE (Code=2)', t_ov_resp));
legend('A 相电流 i_a', 'PWM 使能 (×3)', 'Location', 'northeast');

% (d) 场景 3: 130 ms 硬件过流 -> TIM Break 瞬间封波
subplot(2,2,4); hold on; grid on;
plot(t3_ia, ia3, 'k-', 'LineWidth', 1.1);
stairs(t3_s, st3(:,4)*3, 'r-', 'LineWidth', 1.4);
xline(130, 'k:', 'I_{oc}=25A');
xlim([125 145]); xlabel('时间 t / ms'); ylabel('A 相电流 i_a / A');
title(sprintf('(d) 场景 3: TIM Break %.1f \\mus 硬件封波 (Code=1)', t_hw_resp));
legend('A 相电流 i_a', '硬件 Break 锁存 (×3)', 'Location', 'northeast');

out_png = fullfile(fig_dir, 'L19_STM32G4_Safety_Experiments.png');
exportgraphics(fig, out_png, 'Resolution', 200);
export_vector_fig(fig, strrep(out_png, '.png', '.pdf'));
copyfile(out_png, fullfile(art_dir, 'L19_STM32G4_Safety_Experiments.png'), 'f');
close(fig);
fprintf('\n已导出 E3 实验对比图: %s\n', out_png);
