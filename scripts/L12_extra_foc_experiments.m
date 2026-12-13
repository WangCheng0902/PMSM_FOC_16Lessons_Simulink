%% 第 12 课 (Level 4 双闭环 FOC) 三大实战拓展实验
% 实验 A: 编码器零位偏移故障 (0 deg vs 30 deg vs 60 deg) -> 电流暴涨与铜耗激增
% 实验 B: 超基速电压撞墙与主动弱磁扩速 (n* = 2500 rpm: id*=0 撞墙 vs id*=-10A 破壁)
% 实验 C: 反转超调机理与工业斜坡规划器 (阶跃反转 19.6% 超调 vs 40ms 斜坡柔化近零超调)

pmsm_params;
opts = odeset('MaxStep', 5e-5, 'RelTol', 1e-6);
rpm = @(wm) wm * 30 / pi;

%% ===== 实验 A: 编码器零位偏移故障 (n*=1000 rpm, 100ms 突加 2.0 N*m 负载) =====
[tA0, xA0] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0,    0, 'A'), [0 0.25], zeros(6,1), opts);
[tA1, xA1] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 30,   0, 'A'), [0 0.25], zeros(6,1), opts);
[tA2, xA2] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 60,   0, 'A'), [0 0.25], zeros(6,1), opts);

Is_A0 = hypot(xA0(end,1), xA0(end,2));
Is_A1 = hypot(xA1(end,1), xA1(end,2));
Is_A2 = hypot(xA2(end,1), xA2(end,2));

%% ===== 实验 B: 超基速 2500 rpm 撞墙 vs 主动弱磁 (id* = 0 vs id* = -10 A) =====
[tB0, xB0] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0,   0, 'B'), [0 0.15], zeros(6,1), opts);
[tB1, xB1] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0, -10, 'B'), [0 0.15], zeros(6,1), opts);

%% ===== 实验 C: 满速反转 (+1000 -> -1000 rpm) 阶跃 vs 40ms 斜坡柔化 =====
[tC0, xC0] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0, 0, 'C_step'), [0 0.35], zeros(6,1), opts);
[tC1, xC1] = ode45(@(t,x) foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kp_id, Ki_id, Kp_iq, Ki_iq, Kp_spd, Ki_spd, Kb_spd, I_max, U_max, 0, 0, 'C_ramp'), [0 0.35], zeros(6,1), opts);

fprintf('=== 第 12 课三大拓展实验定量结果 ===\n');
fprintf('[实验A 编码器零位偏移 (1000 rpm, TL=2.0 N*m 稳态相电流幅值 Is)]\n');
fprintf('  偏移  0 deg (正常): Is = %.3f A (铜耗基准 1.00x), 稳态 n = %.2f rpm\n', Is_A0, rpm(xA0(end,3)));
fprintf('  偏移 30 deg:        Is = %.3f A (增至 %.2fx, 铜耗 %.2fx), 稳态 n = %.2f rpm\n', Is_A1, Is_A1/Is_A0, (Is_A1/Is_A0)^2, rpm(xA1(end,3)));
fprintf('  偏移 60 deg:        Is = %.3f A (增至 %.2fx, 铜耗 %.2fx!), 稳态 n = %.2f rpm\n', Is_A2, Is_A2/Is_A0, (Is_A2/Is_A0)^2, rpm(xA2(end,3)));

fprintf('[实验B 超基速 2500 rpm (Eq=183.3V > Umax=179.6V)]\n');
fprintf('  id* =  0 A (不弱磁): 稳态最高仅达 %.2f rpm (电压撞墙无法达标!)\n', rpm(xB0(end,3)));
fprintf('  id* = -10 A (弱磁):  稳态精准锁定 %.2f rpm (成功突破电压墙!)\n', rpm(xB1(end,3)));

segC0 = tC0 >= 0.15; segC1 = tC1 >= 0.15;
minC0 = min(rpm(xC0(segC0,3))); osC0 = (abs(minC0) - 1000)/10;
minC1 = min(rpm(xC1(segC1,3))); osC1 = max(0, (abs(minC1) - 1000)/10);
fprintf('[实验C 满速反转 (+1000 -> -1000 rpm, TL=2.0 N*m)]\n');
fprintf('  直接阶跃反转: 反向峰值 = %.2f rpm (超调 %.2f%%)\n', minC0, osC0);
fprintf('  40ms斜坡反转: 反向峰值 = %.2f rpm (超调 %.2f%%!)\n', minC1, osC1);

%% 绘制 3 联拓展对比图
fig = figure('Name', 'L12 拓展实验: 编码器偏角故障 / 2500rpm弱磁破壁 / 斜坡柔化反转', 'Color', 'w', 'Position', [70 45 960 690]);

subplot(3,1,1);
plot(tA0*1e3, hypot(xA0(:,1), xA0(:,2)), 'k-',  'LineWidth', 1.7); hold on;
plot(tA1*1e3, hypot(xA1(:,1), xA1(:,2)), 'b--', 'LineWidth', 1.6);
plot(tA2*1e3, hypot(xA2(:,1), xA2(:,2)), 'r-.', 'LineWidth', 1.7);
xline(100, 'k:');
ylabel('相电流幅值 I_s [A]'); title('实验A (编码器零位偏移): 同样带载 2 N\cdotm, 偏角 60^\circ 电流翻倍、铜耗暴涨 4 倍!');
legend(sprintf('0^\\circ 正常 (%.2f A)', Is_A0), sprintf('30^\\circ 偏移 (%.2f A)', Is_A1), sprintf('60^\\circ 偏移 (%.2f A)', Is_A2), 'Location', 'southeast'); grid on;

subplot(3,1,2);
plot(tB0*1e3, rpm(xB0(:,3)), 'b--', 'LineWidth', 1.6); hold on;
plot(tB1*1e3, rpm(xB1(:,3)), 'r-',  'LineWidth', 1.8);
yline(2500, 'k:');
ylabel('转速 n [rpm]'); title('实验B (超基速 2500 rpm): i_d^*=0 撞上电压墙停在 2360 rpm vs i_d^*=-10 A 弱磁破壁!');
legend(sprintf('i_d^*=0 A (撞墙 %.0f rpm)', rpm(xB0(end,3))), sprintf('i_d^*=-10 A 弱磁 (锁定 %.0f rpm)', rpm(xB1(end,3))), 'Location', 'southeast'); grid on;

subplot(3,1,3);
plot(tC0*1e3, rpm(xC0(:,3)), 'b--', 'LineWidth', 1.6); hold on;
plot(tC1*1e3, rpm(xC1(:,3)), 'r-',  'LineWidth', 1.8);
yline(-1000, 'k:'); xline(150, 'k:');
xlabel('时间 t [ms]'); ylabel('转速 n [rpm]'); title('实验C (满速反转 +1000->-1000 rpm): 直接阶跃超调 19.6% vs 40ms 斜坡柔化近零超调');
legend(sprintf('直接阶跃反转 (超调 %.1f%%)', osC0), sprintf('40ms 斜坡反转 (超调 %.1f%%)', osC1), 'Location', 'northeast'); grid on;

function dx = foc_l4_ode(t, x, Rs, Ld, Lq, psi_f, pn, J, B, Kt, Kpd, Kid, Kpq, Kiq, Kpw, Kiw, Kb, Imax, Umax, err_deg, id_cmd, mode)
    % x = [id_real; iq_real; wm; int_spd; int_d; int_q]
    id_r = x(1); iq_r = x(2); wm = x(3); int_s = x(4); int_d = x(5); int_q = x(6);
    we = pn * wm;
    dth = err_deg * pi / 180;

    % Reference & Load by experiment
    if strcmp(mode, 'A')
        n_ref = 1000 * (t >= 0.01);
        TL = 2.0 * (t >= 0.10);
    elseif strcmp(mode, 'B')
        n_ref = 2500 * (t >= 0.01);
        TL = 0;
    elseif strcmp(mode, 'C_step')
        n_ref = 1000*(t >= 0.01) - 2000*(t >= 0.15);
        TL = 2.0 * (t >= 0.08);
    else % C_ramp: 40ms smooth ramp from +1000 to -1000 starting at 0.15s
        if t < 0.01, n_ref = 0;
        elseif t < 0.15, n_ref = 1000;
        elseif t < 0.19, n_ref = 1000 - 2000*(t - 0.15)/0.04;
        else, n_ref = -1000;
        end
        TL = 2.0 * (t >= 0.08);
    end
    wm_ref = n_ref * pi / 30;

    % Measured currents in misaligned controller d-q frame (rotated by +dth)
    id_m =  id_r*cos(dth) + iq_r*sin(dth);
    iq_m = -id_r*sin(dth) + iq_r*cos(dth);

    % Outer Speed Loop PI + Back-Calc AW
    ew = wm_ref - wm;
    iq_raw = Kpw*ew + int_s;
    iq_ref = max(-Imax, min(Imax, iq_raw));
    dint_s = Kiw*ew + Kb*(iq_ref - iq_raw);

    % Inner Current Loop PI + FF in controller frame
    ed = id_cmd - id_m;
    eq = iq_ref - iq_m;
    ud_c = Kpd*ed + int_d - we*Lq*iq_m;
    uq_c = Kpq*eq + int_q + we*(Ld*id_m + psi_f);

    % Circular voltage vector saturation (exact inverter linear limit Umax!)
    umag = hypot(ud_c, uq_c);
    if umag > Umax
        scale = Umax / umag;
        ud_c = ud_c * scale;
        uq_c = uq_c * scale;
    end
    dint_d = Kid*ed; if (umag > Umax && ed*ud_c > 0), dint_d = 0; end
    dint_q = Kiq*eq; if (umag > Umax && eq*uq_c > 0), dint_q = 0; end

    % Transform controller voltage back to real rotor d-q frame (rotated by -dth)
    ud_r = ud_c*cos(dth) - uq_c*sin(dth);
    uq_r = ud_c*sin(dth) + uq_c*cos(dth);

    % Real PMSM EM + Mechanical Plant
    did_r = (ud_r - Rs*id_r + we*Lq*iq_r) / Ld;
    diq_r = (uq_r - Rs*iq_r - we*(Ld*id_r + psi_f)) / Lq;
    Te    = Kt * iq_r;
    dwm   = (Te - TL - B*wm) / J;
    dx = [did_r; diq_r; dwm; dint_s; dint_d; dint_q];
end
