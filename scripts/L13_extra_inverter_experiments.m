%% 第 13 课拓展实验: 开关频率权衡 (2kHz vs 10kHz) 与 硬件死区时间畸变 (Dead-Time)
pmsm_params;

%% ===== 实验 A: 开关频率对比 (2 kHz vs 10 kHz vs 25 kHz, m=0.85, 50 Hz RL 负载) =====
fsw_list = [2000, 10000, 25000];
dt = 5e-7; % 0.5 us 仿真步长 (解析度极高)
t = (0:dt:0.04)';
N = length(t);
m = 0.85; w1 = 2*pi*50;
va_ref = m*sin(w1*t); vb_ref = m*sin(w1*t - 2*pi/3); vc_ref = m*sin(w1*t + 2*pi/3);

ia_res = zeros(N, 3);
rip_pp = zeros(1, 3); thd_res = zeros(1, 3);
seg = t >= 0.02; ts = t(seg);

for k = 1:3
    fsw = fsw_list(k);
    Tsw = 1 / fsw;
    % Triangle carrier in [-1, 1]
    ph = mod(t, Tsw) / Tsw;
    tri = 4*abs(ph - 0.5) - 1;
    Sa = double(va_ref >= tri); Sb = double(vb_ref >= tri); Sc = double(vc_ref >= tri);
    ua = (Udc/3) * (2*Sa - Sb - Sc);
    % Forward Euler / exact exponential integration for RL: di/dt = (ua - Rs*i)/Ld
    ia = zeros(N, 1);
    a_exp = exp(-Rs*dt/Ld); b_exp = (1 - a_exp)/Rs;
    for n = 1:N-1
        ia(n+1) = a_exp*ia(n) + b_exp*ua(n);
    end
    ia_res(:, k) = ia;
    ias = ia(seg);
    a1 = (2/0.02)*trapz(ts, ias.*cos(w1*ts)); b1 = (2/0.02)*trapz(ts, ias.*sin(w1*ts));
    ifund = a1*cos(w1*ts) + b1*sin(w1*ts);
    rip = ias - ifund;
    rip_pp(k) = max(rip) - min(rip);
    thd_res(k) = sqrt(trapz(ts, rip.^2) / trapz(ts, ifund.^2)) * 100;
end

%% ===== 实验 B: 死区时间畸变 (低速/低压工况 m=0.12, fsw=10 kHz, Td = 0 vs 3 us) =====
% 死区物理等效: 当电流 i_x > 0 时, 下管续流二极管导通, 实际占空比损失 Td/Tsw -> 等效电压损失 -sign(i_x)*(Td/Tsw)*Udc
m_low = 0.12; % 低速轻载电压幅值仅 0.12 * 155.5 = 18.66 V
Tsw = 1e-4; Td = 3e-6; % 3 us 典型 IGBT 死区时间 -> 死区压降 = (3/100)*311 = 9.33 V!
ph = mod(t, Tsw) / Tsw; tri = 4*abs(ph - 0.5) - 1;
va_l = m_low*sin(w1*t); vb_l = m_low*sin(w1*t - 2*pi/3); vc_l = m_low*sin(w1*t + 2*pi/3);
Sa0 = double(va_l >= tri); Sb0 = double(vb_l >= tri); Sc0 = double(vc_l >= tri);
ua_id = (Udc/3)*(2*Sa0 - Sb0 - Sc0);

% 1) 无死区理想电流
ia_nodt = zeros(N,1);
a_exp = exp(-Rs*dt/Ld); b_exp = (1 - a_exp)/Rs;
for n = 1:N-1, ia_nodt(n+1) = a_exp*ia_nodt(n) + b_exp*ua_id(n); end

% 2) 有 3 us 死区 (逐拍精确延迟上升沿 Td=6 步, 死区期间由电流方向决定续流电平)
dstep = round(Td / dt); % 6 steps = 3 us
Sa_up = [zeros(dstep,1); Sa0(1:end-dstep)] & Sa0; % 上管延迟开通
Sa_dn = [zeros(dstep,1); (~Sa0(1:end-dstep))] & (~Sa0); % 下管延迟开通
Sb_up = [zeros(dstep,1); Sb0(1:end-dstep)] & Sb0;
Sb_dn = [zeros(dstep,1); (~Sb0(1:end-dstep))] & (~Sb0);
Sc_up = [zeros(dstep,1); Sc0(1:end-dstep)] & Sc0;
Sc_dn = [zeros(dstep,1); (~Sc0(1:end-dstep))] & (~Sc0);

ia_dt = zeros(N,1); ib_dt = zeros(N,1); ic_dt = zeros(N,1);
for n = 1:N-1
    % Dead-time pole voltage: if both off, diode clamps to 0 if i>0 else Udc
    if Sa_up(n), uao = Udc; elseif Sa_dn(n), uao = 0; else, uao = (ia_dt(n) <= 0)*Udc; end
    if Sb_up(n), ubo = Udc; elseif Sb_dn(n), ubo = 0; else, ubo = (ib_dt(n) <= 0)*Udc; end
    if Sc_up(n), uco = Udc; elseif Sc_dn(n), uco = 0; else, uco = (ic_dt(n) <= 0)*Udc; end
    uNo_n = (uao + ubo + uco)/3;
    ia_dt(n+1) = a_exp*ia_dt(n) + b_exp*(uao - uNo_n);
    ib_dt(n+1) = a_exp*ib_dt(n) + b_exp*(ubo - uNo_n);
    ic_dt(n+1) = a_exp*ic_dt(n) + b_exp*(uco - uNo_n);
end

% 计算低速无死区 vs 有死区 THD 与基波幅值
calc_thd = @(y) deal(hypot((2/0.02)*trapz(ts,y(seg).*cos(w1*ts)), (2/0.02)*trapz(ts,y(seg).*sin(w1*ts))), ...
    sqrt(trapz(ts, (y(seg) - ((2/0.02)*trapz(ts,y(seg).*cos(w1*ts))*cos(w1*ts) + (2/0.02)*trapz(ts,y(seg).*sin(w1*ts))*sin(w1*ts))).^2) / ...
         trapz(ts, ((2/0.02)*trapz(ts,y(seg).*cos(w1*ts))*cos(w1*ts) + (2/0.02)*trapz(ts,y(seg).*sin(w1*ts))*sin(w1*ts)).^2))*100);
[I_nodt, thd_nodt] = calc_thd(ia_nodt);
[I_dt,   thd_dt]   = calc_thd(ia_dt);

fprintf('=== 第 13 课拓展实验定量结果 ===\n');
fprintf('[实验A 开关频率对电流纹波的影响 (m=0.85)]\n');
for k = 1:3
    fprintf('  f_sw = %2d kHz: 纹波峰峰值 = %.3f A, 电流 THD = %.2f%%\n', fsw_list(k)/1e3, rip_pp(k), thd_res(k));
end
fprintf('[实验B 3 us 硬件死区在低速低压下的畸变 (m=0.12, f_sw=10 kHz)]\n');
fprintf('  无死区 (理想): 基波=%.3f A, 电流 THD=%.2f%%\n', I_nodt, thd_nodt);
fprintf('  3 us 死区:     基波=%.3f A (幅值严重缩水 %.1f%%!), 电流 THD=%.2f%% (明显过零平顶畸变!)\n', ...
    I_dt, (1 - I_dt/I_nodt)*100, thd_dt);

%% 绘制 2 联拓展图
fig = figure('Name', 'L13 拓展实验: 开关频率对比 (2kHz vs 10kHz) 与 3us 死区过零畸变', 'Color', 'w', 'Position', [80 70 960 600]);

subplot(2,1,1);
plot(t*1e3, ia_res(:,1), 'b-', 'LineWidth', 1.2); hold on;
plot(t*1e3, ia_res(:,2), 'r-', 'LineWidth', 1.6);
xlim([20 40]);
ylabel('A 相电流 i_a [A]');
title(sprintf('实验A (开关频率权衡): 2 kHz 锯齿纹波 %.2f A (THD %.2f%%) vs 10 kHz 仅 %.2f A (THD %.2f%%)', ...
    rip_pp(1), thd_res(1), rip_pp(2), thd_res(2)));
legend('f_{sw} = 2 kHz (粗大锯齿)', 'f_{sw} = 10 kHz (平滑正弦)', 'Location', 'northeast'); grid on;

subplot(2,1,2);
plot(t*1e3, ia_nodt, 'b--', 'LineWidth', 1.5); hold on;
plot(t*1e3, ia_dt,   'r-',  'LineWidth', 1.8);
xlim([20 40]);
xlabel('时间 t [ms]'); ylabel('低速 A 相电流 i_a [A]');
title(sprintf('实验B (3 us 硬件死区畸变, m=0.12): 基波暴跌 %.1f%%, 过零处出现典型"平顶钳位" (THD 飙至 %.2f%%!)', ...
    (1 - I_dt/I_nodt)*100, thd_dt));
legend(sprintf('无死区 (THD %.2f%%)', thd_nodt), sprintf('3 us 死区 (THD %.2f%%)', thd_dt), 'Location', 'northeast'); grid on;
