%% 第 11 课拓展实验: 转速环三大经典工程现象可视化验证
% 实验 A: 大惯量 (5J) 下的积分饱和灾难 (无抗饱和 vs 反计算抗饱和)
% 实验 B: PI vs IP 控制器 (同等抗负载能力下彻底消除启动超调!)
% 实验 C: 内外环频带冲突 (wcs = 200 rad/s 合理分离 vs wcs = 800 rad/s 逼近电流环引发高频振荡)

pmsm_params;
opts = odeset('MaxStep', 1e-4, 'RelTol', 1e-6);

%% ===== 实验 A: 大惯量 5J 启动 (0 -> 1000 rpm at 10ms) =====
J_big = 5 * J;
% 控制器仍用标称参数 (或按5J未重整定/已重整定; 这里用标称参数模拟未知大惯量负载接入)
% 为了公平演示饱和危害, 按 5J 整定也可, 这里演示 5J 负载下用 5J 标称增益 (确保同样 wcs=200 但饱和时间拉长5倍!)
Kpw_big = J_big * wcs / Kt;
Kiw_big = Kpw_big * wcs / h_spd;
Kb_big  = Kiw_big / Kpw_big;

[tA0, xA0] = ode45(@(t,x) spd_loop_ode(t, x, J_big, B, Kt, wcc, Kpw_big, Kiw_big, 0,      I_max, 'PI', 0), [0 0.30], [0;0;0], opts);
[tA1, xA1] = ode45(@(t,x) spd_loop_ode(t, x, J_big, B, Kt, wcc, Kpw_big, Kiw_big, Kb_big, I_max, 'PI', 0), [0 0.30], [0;0;0], opts);

%% ===== 实验 B: PI vs IP 控制器 (标称 J, 10ms启动1000rpm + 150ms突加2Nm负载) =====
[tB_pi, xB_pi] = ode45(@(t,x) spd_loop_ode(t, x, J, B, Kt, wcc, Kp_spd, Ki_spd, Kb_spd, I_max, 'PI', 1), [0 0.30], [0;0;0], opts);
[tB_ip, xB_ip] = ode45(@(t,x) spd_loop_ode(t, x, J, B, Kt, wcc, Kp_spd, Ki_spd, Kb_spd, I_max, 'IP', 1), [0 0.30], [0;0;0], opts);

%% ===== 实验 C: 内外环频带冲突 (wcs = 200 vs wcs = 800 rad/s, 电流环 wcc = 1000) =====
wcs_bad = 800;
Kpw_bad = J * wcs_bad / Kt;
Kiw_bad = Kpw_bad * wcs_bad / h_spd;
Kb_bad  = Kiw_bad / Kpw_bad;

[tC0, xC0] = ode45(@(t,x) spd_loop_ode(t, x, J, B, Kt, wcc, Kp_spd,  Ki_spd,  Kb_spd, I_max, 'PI', 0), [0 0.12], [0;0;0], opts);
[tC1, xC1] = ode45(@(t,x) spd_loop_ode(t, x, J, B, Kt, wcc, Kpw_bad, Kiw_bad, Kb_bad, I_max, 'PI', 0), [0 0.12], [0;0;0], opts);

%% 打印精确量化结果
rpm = @(wm) wm * 30 / pi;
fprintf('=== 第 11 课三大拓展实验定量结果 ===\n');
fprintf('[实验A 大惯量 5J 抗饱和对比 (0 -> 1000 rpm)]\n');
fprintf('  无抗饱和 (Kb=0):     峰值=%.2f rpm (超调 %.2f%%)\n', max(rpm(xA0(:,1))), (max(rpm(xA0(:,1)))-1000)/10);
fprintf('  反计算抗饱和 (Kb=40): 峰值=%.2f rpm (超调 %.2f%%)\n', max(rpm(xA1(:,1))), (max(rpm(xA1(:,1)))-1000)/10);

segB_st = @(t) (t >= 0.01) & (t < 0.15);
segB_ld = @(t) (t >= 0.15);
fprintf('[实验B PI vs IP 控制器 (10ms启动 + 150ms突加2 N*m)]\n');
fprintf('  传统 PI: 启动峰值=%.2f rpm (超调 %.2f%%), 突加负载最大跌落=%.2f rpm\n', ...
    max(rpm(xB_pi(segB_st(tB_pi),1))), (max(rpm(xB_pi(segB_st(tB_pi),1)))-1000)/10, 1000 - min(rpm(xB_pi(segB_ld(tB_pi),1))));
fprintf('  改型 IP: 启动峰值=%.2f rpm (超调 %.2f%%), 突加负载最大跌落=%.2f rpm\n', ...
    max(rpm(xB_ip(segB_st(tB_ip),1))), (max(rpm(xB_ip(segB_st(tB_ip),1)))-1000)/10, 1000 - min(rpm(xB_ip(segB_ld(tB_ip),1))));

fprintf('[实验C 内外环频带冲突 (wcc=1000 rad/s)]\n');
fprintf('  合理分离 (wcs=200): 启动峰值=%.2f rpm (超调 %.2f%%), 平滑收敛\n', max(rpm(xC0(:,1))), (max(rpm(xC0(:,1)))-1000)/10);
fprintf('  频带冲突 (wcs=800): 启动峰值=%.2f rpm (超调 %.2f%%), 剧烈振荡!\n', max(rpm(xC1(:,1))), (max(rpm(xC1(:,1)))-1000)/10);

%% 绘制 3 联对比图
fig = figure('Name', 'L11 拓展实验: 大惯量抗饱和 / PI vs IP 零超调 / 内外环频带冲突', 'Color', 'w', 'Position', [70 50 960 680]);

subplot(3,1,1);
plot(tA0*1e3, rpm(xA0(:,1)), 'b--', 'LineWidth', 1.6); hold on;
plot(tA1*1e3, rpm(xA1(:,1)), 'r-',  'LineWidth', 1.8);
yline(1000, 'k:');
ylabel('转速 n [rpm]'); title('实验A (5倍大惯量 5J): 无抗饱和导致剧烈飞冲 vs 反计算抗饱和平稳收口');
legend(sprintf('无抗饱和 (超调 %.1f%%)', (max(rpm(xA0(:,1)))-1000)/10), ...
       sprintf('反计算抗饱和 (超调 %.1f%%)', (max(rpm(xA1(:,1)))-1000)/10), 'Location', 'southeast'); grid on;

subplot(3,1,2);
plot(tB_pi*1e3, rpm(xB_pi(:,1)), 'b--', 'LineWidth', 1.6); hold on;
plot(tB_ip*1e3, rpm(xB_ip(:,1)), 'r-',  'LineWidth', 1.8);
xline(150, 'k:'); yline(1000, 'k:');
ylabel('转速 n [rpm]'); title('实验B (PI vs IP 控制器): 突加负载跌落完全一致, 但 IP 启动近乎零超调!');
legend(sprintf('传统 PI (超调 %.1f%%)', (max(rpm(xB_pi(segB_st(tB_pi),1)))-1000)/10), ...
       sprintf('IP 控制器 (超调 %.2f%%)', max(0, (max(rpm(xB_ip(segB_st(tB_ip),1)))-1000)/10)), 'Location', 'southeast'); grid on;

subplot(3,1,3);
plot(tC0*1e3, rpm(xC0(:,1)), 'r-',  'LineWidth', 1.8); hold on;
plot(tC1*1e3, rpm(xC1(:,1)), 'b--', 'LineWidth', 1.5);
yline(1000, 'k:');
xlabel('时间 t [ms]'); ylabel('转速 n [rpm]'); title('实验C (内外环频带冲突, w_{cc}=1000): w_{cs}=800 逼近电流环引发剧烈高频振荡!');
legend('合理分离 (w_{cs}=200 rad/s)', '频带冲突 (w_{cs}=800 rad/s)', 'Location', 'southeast'); grid on;

function dx = spd_loop_ode(t, x, J, B, Kt, wcc, Kpw, Kiw, Kb, Imax, mode, load_en)
    % x = [wm; iq_act; int_spd]
    wm = x(1); iq = x(2); int_s = x(3);
    wm_ref = (1000 * pi / 30) * (t >= 0.01);
    TL = 2.0 * load_en * (t >= 0.15);
    e = wm_ref - wm;
    if strcmp(mode, 'PI')
        iq_raw = Kpw * e + int_s;
    else % IP controller: P acts only on -wm feedback, I acts on error e
        iq_raw = -Kpw * wm + int_s;
    end
    iq_sat = max(-Imax, min(Imax, iq_raw));
    dint   = Kiw * e + Kb * (iq_sat - iq_raw);
    diq    = wcc * (iq_sat - iq);
    dwm    = (Kt * iq - TL - B * wm) / J;
    dx     = [dwm; diq; dint];
end
