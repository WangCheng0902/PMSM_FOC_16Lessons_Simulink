%% 第 10 课拓展实验: 前馈解耦的两大实战验证
% 实验 A: 参数失配鲁棒性 (真实 L 饱和下降 25%, psi_f 高温下降 10%, 控制器仍用标称值)
% 实验 B: 高速放大效应 (n = 2000 rpm 高速下纯 PI vs 前馈解耦的巨大差距)

pmsm_params;

% 闭环电流环 ODE: x = [id; iq; int_d; int_q]
% ff_mode: 0=纯PI, 1=标称参数前馈
opts = odeset('MaxStep', 5e-5, 'RelTol', 1e-6);

run_case = @(n_rpm, Ld_real, Lq_real, psif_real, ff_en) ode45(@(t,x) ...
    curr_loop_ode(t, x, n_rpm, Rs, Ld_real, Lq_real, psif_real, ...
                  Ld, Lq, psi_f, pn, Kp_id, Ki_id, Kp_iq, Ki_iq, U_max, ff_en), ...
    [0 0.06], [0;0;0;0], opts);

%% 实验 A: n = 1000 rpm, 对比 纯PI / 参数失配前馈(0.75L, 0.90psif) / 精确前馈
[tA0, xA0] = run_case(1000, Ld, Lq, psi_f, 0);
[tA1, xA1] = run_case(1000, 0.75*Ld, 0.75*Lq, 0.90*psi_f, 1);
[tA2, xA2] = run_case(1000, Ld, Lq, psi_f, 1);

%% 实验 B: n = 2000 rpm 高速工况, 对比 纯PI vs 前馈解耦
[tB0, xB0] = run_case(2000, Ld, Lq, psi_f, 0);
[tB1, xB1] = run_case(2000, Ld, Lq, psi_f, 1);

fprintf('=== 第 10 课两大拓展实验定量结果 ===\n');
fprintf('[实验A 参数失配 (1000rpm, 真实0.75L/0.90psif)]\n');
fprintf('  纯PI:         0~10ms负冲 = %.2f A, 10ms阶跃id峰 = %.3f A\n', min(xA0(tA0<0.01,2)), max(abs(xA0(tA0>=0.01 & tA0<0.035,1))));
fprintf('  失配前馈:     0~10ms正冲 = +%.2f A, 10ms阶跃id峰 = %.3f A, 末段稳态iq=%.4f A (仍零静差!)\n', ...
    max(xA1(tA1<0.01,2)), max(abs(xA1(tA1>=0.01 & tA1<0.035,1))), xA1(end,2));
fprintf('  精确前馈:     0~10ms冲击 =  %.4f A, 10ms阶跃id峰 = %.4f A\n', min(xA2(tA2<0.01,2)), max(abs(xA2(:,1))));
fprintf('[实验B 高速工况 (2000rpm, Eq=146.6V)]\n');
fprintf('  纯PI:         0~10ms负冲 = %.2f A, 10ms阶跃id峰 = %.3f A (剧烈失耦!)\n', min(xB0(tB0<0.01,2)), max(abs(xB0(tB0>=0.01 & tB0<0.035,1))));
fprintf('  前馈解耦:     0~10ms冲击 =  %.4f A, 10ms阶跃id峰 = %.4f A (依然纹丝不动!)\n', min(xB1(tB1<0.01,2)), max(abs(xB1(:,1))));

%% 绘制 2x2 直观对比图
fig = figure('Name', 'L10 拓展实验: 参数失配鲁棒性 vs 高速(2000rpm)解耦威力', 'Color', 'w', 'Position', [70 50 1000 640]);

subplot(2,2,1);
plot(tA0*1e3, xA0(:,2), 'b--', 'LineWidth', 1.5); hold on;
plot(tA1*1e3, xA1(:,2), 'm-.', 'LineWidth', 1.7);
plot(tA2*1e3, xA2(:,2), 'r-',  'LineWidth', 1.8);
xline(10,'k:'); xline(35,'k:');
ylabel('i_q [A]'); title('实验A (1000rpm): 参数失配对 i_q 跟踪的影响');
legend('纯PI', '失配前馈(0.75L/0.9\psi_f)', '精确前馈', 'Location', 'southeast'); grid on;

subplot(2,2,2);
plot(tA0*1e3, xA0(:,1), 'b--', 'LineWidth', 1.5); hold on;
plot(tA1*1e3, xA1(:,1), 'm-.', 'LineWidth', 1.7);
plot(tA2*1e3, xA2(:,1), 'r-',  'LineWidth', 1.8);
xline(10,'k:'); xline(35,'k:');
ylabel('i_d [A]'); title('实验A (1000rpm): 即使参数错25%, id扰动仍大幅缩小!');
legend('纯PI (+1.25 A)', '失配前馈 (仅 -0.39 A)', '精确前馈 (0.00 A)', 'Location', 'northeast'); grid on;

subplot(2,2,3);
plot(tB0*1e3, xB0(:,2), 'b--', 'LineWidth', 1.6); hold on;
plot(tB1*1e3, xB1(:,2), 'r-',  'LineWidth', 1.9);
xline(10,'k:'); xline(35,'k:');
xlabel('时间 t [ms]'); ylabel('i_q [A]');
title('实验B (2000rpm高速): 纯PI反电势负冲飙至 -9.5 A!');
legend('纯PI (无前馈)', 'PI + 前馈解耦', 'Location', 'southeast'); grid on;

subplot(2,2,4);
plot(tB0*1e3, xB0(:,1), 'b--', 'LineWidth', 1.6); hold on;
plot(tB1*1e3, xB1(:,1), 'r-',  'LineWidth', 1.9);
xline(10,'k:'); xline(35,'k:');
xlabel('时间 t [ms]'); ylabel('i_d [A]');
title('实验B (2000rpm高速): 纯PI直轴串扰飙破 +2.3 A!');
legend('纯PI (剧烈耦合)', 'PI + 前馈解耦 (0.00 A)', 'Location', 'northeast'); grid on;

function dx = curr_loop_ode(t, x, n_rpm, Rs, Ld_r, Lq_r, pf_r, Ld_n, Lq_n, pf_n, pn, Kpd, Kid, Kpq, Kiq, Umax, ff_en)
    id = x(1); iq = x(2); int_d = x(3); int_q = x(4);
    we = pn * n_rpm * pi / 30;
    id_ref = 0;
    iq_ref = 5.0*(t >= 0.01) - 3.0*(t >= 0.035);
    ed = id_ref - id;
    eq = iq_ref - iq;
    ud_ff = -we * Lq_n * iq * ff_en;
    uq_ff =  we * (Ld_n * id + pf_n) * ff_en;
    ud = max(-Umax, min(Umax, Kpd*ed + int_d + ud_ff));
    uq = max(-Umax, min(Umax, Kpq*eq + int_q + uq_ff));
    did = (ud - Rs*id + we*Lq_r*iq) / Ld_r;
    diq = (uq - Rs*iq - we*(Ld_r*id + pf_r)) / Lq_r;
    dint_d = Kid*ed; if (int_d >= Umax && ed > 0) || (int_d <= -Umax && ed < 0), dint_d = 0; end
    dint_q = Kiq*eq; if (int_q >= Umax && eq > 0) || (int_q <= -Umax && eq < 0), dint_q = 0; end
    dx = [did; diq; dint_d; dint_q];
end
