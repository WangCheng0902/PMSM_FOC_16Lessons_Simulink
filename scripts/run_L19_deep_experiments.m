%% E3 (L19) 深度工程探讨三大对比小实验
% Q1: 安全停机策略对比 — ASC 主动短路制动 vs Freewheel 全关管自由滑行 (含高速 UGO 反电势分析)
% Q2: 预定位 180 度磁极死点 — 单段 0° 预定位 vs 两段式 (90°->0°) 破死点预定位
% Q3: 硬件 TIM Break (<5 us) vs 软件 10 kHz (100 us) vs 软件 1 kHz (1 ms) 过流保护延迟对比

cd(fileparts(mfilename('fullpath')));
pmsm_params_e3_safety;

fig_dir = fullfile(fileparts(pwd), 'reports', 'latex', 'figures');
art_dir = 'C:\Users\WangCheng\.gemini\antigravity\brain\67a6b7f9-1f8a-45a3-bc1d-e67d539cc4ac';
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

set_param(0, 'ErrorIfLoadNewModel', 'off');
mdl = 'L19_STM32G4_Stateflow_Safety';
if ~bdIsLoaded(mdl), load_system(fullfile(fileparts(pwd), 'models', [mdl '.slx'])); end

%% =========================================================================
%  Q1: ASC 主动短路制动 (L19 实测) vs Freewheel 全关管自由滑行 + 高速 UGO 判据
%  =========================================================================
fprintf('\n[Q1] 运行 ASC 主动短路制动 vs Freewheel 自由滑行对比实验...\n');
% 1a) L19 实测: 130ms 触发 OV 保护 (Sa=Sb=Sc=0 => ASC 主动短路), 分别测试有载 TL=2 N·m 与空载 TL=0
assignin('base', 'fault_oc_time', 10.0);
assignin('base', 'fault_ov_time', 0.130);
assignin('base', 'fault_ov_val',  410.0);
out_asc_load = sim(mdl, 'StopTime', '0.22');

% 切为空载 TL=0 对比 ASC 刹停
set_param([mdl '/Load_Torque_TL'], 'After', '0');
out_asc_noload = sim(mdl, 'StopTime', '0.22');
set_param([mdl '/Load_Torque_TL'], 'After', '2'); % 立即恢复

t_asc_L = out_asc_load.yout.getElement(2).Values.Time;
n_asc_L = out_asc_load.yout.getElement(2).Values.Data;
ia_asc_L = out_asc_load.yout.getElement(4).Values.Data(:,1);
ti_asc_L = out_asc_load.yout.getElement(4).Values.Time;

t_asc_0 = out_asc_noload.yout.getElement(2).Values.Time;
n_asc_0 = out_asc_noload.yout.getElement(2).Values.Data;

% 1b) 同等物理参数下高阻态 Freewheel (关断全 6 管, 1000 rpm < UGO 阈值 2450 rpm => 电流迅速归零, 仅靠 B*wm + TL 滑行)
% 从 t = 0.130 s 的实测初值 n0 开始用精确机械方程积分: J*dwm/dt = -B*wm - TL
[~, idx130_L] = min(abs(t_asc_L - 0.130));
[~, idx130_0] = min(abs(t_asc_0 - 0.130));
n0_L = n_asc_L(idx130_L); wm0_L = n0_L * pi / 30;
n0_0 = n_asc_0(idx130_0); wm0_0 = n0_0 * pi / 30;

dt_fw = 1e-4;
t_fw = (0.130 : dt_fw : 0.220)';
wm_fw_0 = wm0_0 * exp(-(B/J)*(t_fw - 0.130));
wm_fw_L = (wm0_L + 2.0/B) * exp(-(B/J)*(t_fw - 0.130)) - 2.0/B;
n_fw_0 = wm_fw_0 * 30 / pi;
n_fw_L = wm_fw_L * 30 / pi;

% 1c) 高速不可控整流 (UGO) 反电势线电压峰值随转速变化: E_ll_peak = sqrt(3) * pn * wm * psi_f
n_sweep = linspace(0, 3500, 351);
E_ll_pk = sqrt(3) * pn * (n_sweep * pi / 30) * psi_f;
n_ugo_th = Udc / (sqrt(3) * pn * psi_f) * 30 / pi;

% 提取量化指标
idx_z_asc0 = find(t_asc_0 >= 0.130 & n_asc_0 <= 100, 1);
t_stop_asc0 = (t_asc_0(idx_z_asc0) - 0.130)*1e3;
idx_z_ascL = find(t_asc_L >= 0.130 & n_asc_L <= 0, 1);
t_stop_ascL = (t_asc_L(idx_z_ascL) - 0.130)*1e3;
idx_z_fwL  = find(n_fw_L <= 0, 1);
t_stop_fwL = (t_fw(idx_z_fwL) - 0.130)*1e3;
ia_peak_asc = max(abs(ia_asc_L(ti_asc_L >= 0.130 & ti_asc_L <= 0.150)));

fprintf('  [Q1 量化] 空载 1000rpm 封波: ASC 降至<100rpm仅需 %.1f ms (末速 %.1f rpm) | Freewheel 90ms后仍余 %.1f rpm (时间常数 tau_m=%.0f ms)\n', ...
    t_stop_asc0, n_asc_0(end), n_fw_0(end), (J/B)*1e3);
fprintf('  [Q1 量化] 2 N·m有载封波: ASC 过零 %.1f ms, 末速 %.1f rpm (峰值制动电流 %.2f A) | Freewheel 过零 %.1f ms, 末速 %.1f rpm (持续加速失控!)\n', ...
    t_stop_ascL, n_asc_L(end), ia_peak_asc, t_stop_fwL, n_fw_L(end));
fprintf('  [Q1 量化] 不可控整流 UGO 临界转速: n_UGO = %.1f r/min (超过此速全关管将反充炸母线电容!)\n', n_ugo_th);

f1 = figure('Position', [80 80 1050 420], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1);
plot(t_asc_0*1e3, n_asc_0, 'k-', 'LineWidth', 1.7); hold on;
plot(t_fw*1e3, n_fw_0, 'k--', 'LineWidth', 1.4);
plot(t_asc_L*1e3, n_asc_L, 'b-', 'LineWidth', 1.7);
plot(t_fw*1e3, n_fw_L, 'r:', 'LineWidth', 1.8);
xline(130, 'k:', '130 ms 故障封波', 'LabelVerticalAlignment', 'top', 'LabelHorizontalAlignment', 'right');
yline(0, 'Color', [0.5 0.5 0.5], 'LineStyle', '-');
grid on; xlim([115 220]); ylim([-800 1200]);
xlabel('时间 t / ms'); ylabel('转速 n / (r/min)');
title('(a) 130 ms 封波后转速对比: ASC 主动短路 vs Freewheel 自由滑行');
legend('ASC 主动短路 (空载)', 'Freewheel 全关管 (空载)', ...
       'ASC 主动短路 (2 N\cdotm 恒载)', 'Freewheel 全关管 (2 N\cdotm 恒载)', ...
       'Location', 'southwest', 'FontSize', 8.5);

subplot(1,2,2);
plot(n_sweep, E_ll_pk, 'k-', 'LineWidth', 1.8); hold on;
yline(Udc, 'r--', sprintf('母线电压 U_{dc} = %.0f V', Udc), 'LineWidth', 1.4, 'LabelHorizontalAlignment', 'left');
xline(n_ugo_th, 'b:', sprintf('UGO 临界转速 %.0f r/min', n_ugo_th), 'LineWidth', 1.4, 'LabelVerticalAlignment', 'bottom');
area(n_sweep(n_sweep>=n_ugo_th), E_ll_pk(n_sweep>=n_ugo_th), Udc, 'FaceColor', [1 0.85 0.85], 'EdgeColor', 'none', 'FaceAlpha', 0.6);
grid on; xlim([0 3500]); ylim([0 460]);
xlabel('机械转速 n / (r/min)'); ylabel('线反电势峰值 E_{ll,pk} / V');
title('(b) 高速全关管不可控整流 (UGO) 过压风险边界');
text(2550, 390, {'UGO 危险区:', '反电势 > U_{dc}', '二极管反充炸电容!'}, 'Color', [0.75 0 0], 'FontSize', 8.5, 'FontWeight', 'bold');

exportgraphics(f1, fullfile(fig_dir, 'L19_Q1_ASC_vs_Freewheel.png'), 'Resolution', 240);
export_vector_fig(f1, fullfile(fig_dir, 'L19_Q1_ASC_vs_Freewheel.pdf'));
copyfile(fullfile(fig_dir, 'L19_Q1_ASC_vs_Freewheel.png'), fullfile(art_dir, 'L19_Q1_ASC_vs_Freewheel.png'));
close(f1);

%% =========================================================================
%  Q2: 预定位 180° 磁极死点 — 单段 0° 预定位 vs 两段式 (90°->0°) 预定位
%  =========================================================================
fprintf('\n[Q2] 运行预定位 180° 磁极死点对比实验 (单段 0° vs 两段 90°->0°)...\n');
I_al = 3.0;
dt_q2 = 2e-4;
t_q2 = (0 : dt_q2 : 0.450)';

sim_align = @(th0_deg, two_stage) run_align_sim(th0_deg, two_stage, t_q2, I_al, pn, psi_f, J, B);

[th_45_1,  ~] = sim_align(45,    false);
[th_179_1, ~] = sim_align(179.5, false);
[th_180_1, ~] = sim_align(180.0, false);
[th_180_2, ~] = sim_align(180.0, true);
[th_179_2, ~] = sim_align(179.5, true);

fprintf('  [Q2 量化] 45°初角 单段0°: 450ms终角=%.2f°\n', th_45_1(end));
fprintf('  [Q2 量化] 179.5°初角 单段0°: 50ms时仍滞留 %.2f°, 450ms终角=%.2f°\n', th_179_1(251), th_179_1(end));
fprintf('  [Q2 量化] 180.0°初角 单段0°: 450ms终角=%.2f° (永久卡死在 180° 死点!)\n', th_180_1(end));
fprintf('  [Q2 量化] 180.0°初角 两段式(90° 40ms -> 0°): 40ms踢出至 %.1f°, 450ms终角=%.2f° (精准归零!)\n', th_180_2(201), th_180_2(end));

f2 = figure('Position', [80 80 1050 400], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1);
plot(t_q2*1e3, th_45_1,  'b-',  'LineWidth', 1.4); hold on;
plot(t_q2*1e3, th_179_1, 'm--', 'LineWidth', 1.4);
plot(t_q2*1e3, th_180_1, 'r-',  'LineWidth', 2.0);
grid on; xlim([0 450]); ylim([-180 200]);
xlabel('时间 t / ms'); ylabel('转子电角度 \theta_e / (°)');
title('(a) 单段 0° 直流预定位 (i_d^* = 3 A): 180° 陷入死点与欠阻尼摆动');
legend('\theta_{e0} = 45° (欠阻尼收敛)', '\theta_{e0} = 179.5° (前50ms滞留蠕动)', '\theta_{e0} = 180.0° (永久卡死!)', ...
       'Location', 'southeast', 'FontSize', 8.5);

subplot(1,2,2);
plot(t_q2*1e3, th_180_1, 'r--', 'LineWidth', 1.5); hold on;
plot(t_q2*1e3, th_180_2, 'k-',  'LineWidth', 1.7);
plot(t_q2*1e3, th_179_2, 'b:',  'LineWidth', 1.5);
xline(40, 'k:', '40 ms: 90° \rightarrow 0° 切换', 'LabelVerticalAlignment', 'bottom');
grid on; xlim([0 450]); ylim([-180 200]);
xlabel('时间 t / ms'); ylabel('转子电角度 \theta_e / (°)');
title('(b) 两段式破死点预定位 (先 90° 踢出 40 ms, 再 0° 锁零)');
legend('单段 0° (\theta_{e0}=180° 卡死)', '两段式 (\theta_{e0}=180° 顺利归零)', '两段式 (\theta_{e0}=179.5° 顺利归零)', ...
       'Location', 'southeast', 'FontSize', 8.5);

exportgraphics(f2, fullfile(fig_dir, 'L19_Q2_Align_Deadzone.png'), 'Resolution', 240);
export_vector_fig(f2, fullfile(fig_dir, 'L19_Q2_Align_Deadzone.pdf'));
copyfile(fullfile(fig_dir, 'L19_Q2_Align_Deadzone.png'), fullfile(art_dir, 'L19_Q2_Align_Deadzone.png'));
close(f2);

%% =========================================================================
%  Q3: 硬件 TIM Break (<5 us) vs 软件 10 kHz (100 us) vs 软件 1 kHz (1 ms) 过流保护延迟
%  =========================================================================
fprintf('\n[Q3] 运行硬件 vs 软件过流保护延迟短路电流飙升对比实验...\n');
% 模拟母线电压 U_sc = 311 V 直接施加于相间短路回路 (2*Ls, 2*Rs 或单相 Ls, Rs):
% 这里对比两种真实电机电感:
%   Case A: 本课题实验室电机 (Ls = 8.5 mH, Rs = 2.875 Ohm, U_sc = 311 V, 触发阈值 I_th = 18 A)
%   Case B: 典型车规/伺服低电感电机 (Ls = 1.0 mH, Rs = 0.25 Ohm, U_sc = 311 V, 触发阈值 I_th = 18 A)
t_q3 = linspace(0, 1.5e-3, 1501); % 0 ~ 1.5 ms, 步长 1 us
U_sc = Udc; % 311 V 母线直通/相间短路最恶劣工况

% 精确解析解: di/dt = (U_sc - R*i)/L, 起始电流 I0 = 3 A
I0 = 3.0;
i_lab = (U_sc/Rs) + (I0 - U_sc/Rs) * exp(-(Rs/Ld)*t_q3);
Ls_ev = 1.0e-3; Rs_ev = 0.25;
i_ev  = (U_sc/Rs_ev) + (I0 - U_sc/Rs_ev) * exp(-(Rs_ev/Ls_ev)*t_q3);

% 找到越过 18 A 阈值的时刻 t_th
t_th_lab = t_q3(find(i_lab >= I_oc_hw, 1));
t_th_ev  = t_q3(find(i_ev  >= I_oc_hw, 1));

delays = [5e-6, 100e-6, 1000e-6]; % 5 us (HW), 100 us (10 kHz), 1000 us (1 kHz)
lbls   = {'HW TIM Break (5 us)', 'SW 10kHz ISR (100 us)', 'SW 1kHz Stateflow (1 ms)'};
ipk_lab = zeros(1,3); ipk_ev = zeros(1,3);
for k = 1:3
    ipk_lab(k) = (U_sc/Rs) + (I0 - U_sc/Rs) * exp(-(Rs/Ld)*(t_th_lab + delays(k)));
    ipk_ev(k)  = (U_sc/Rs_ev) + (I0 - U_sc/Rs_ev) * exp(-(Rs_ev/Ls_ev)*(t_th_ev + delays(k)));
    fprintf('  [Q3 %s] 实验室8.5mH峰值=%.1f A | 工业1.0mH峰值=%.1f A\n', lbls{k}, ipk_lab(k), ipk_ev(k));
end

f3 = figure('Position', [80 80 1050 400], 'Color', 'w', 'Visible', 'off');
subplot(1,2,1);
plot(t_q3*1e3, i_lab, 'k-', 'LineWidth', 1.8); hold on;
yline(I_oc_hw, 'b--', '比较器阈值 18 A', 'LineWidth', 1.2);
cols = {'g', 'm', 'r'};
mk = {'o', 's', '^'};
for k = 1:3
    tk = (t_th_lab + delays(k))*1e3;
    plot(tk, ipk_lab(k), mk{k}, 'MarkerFaceColor', cols{k}, 'MarkerEdgeColor', 'k', 'MarkerSize', 7);
    if k == 3
        text(tk-0.04, ipk_lab(k)+1.5, sprintf('%s: %.1f A', lbls{k}, ipk_lab(k)), 'FontSize', 8.5, 'HorizontalAlignment', 'right');
    elseif k == 2
        text(tk+0.03, ipk_lab(k)+2.0, sprintf('%s: %.1f A', lbls{k}, ipk_lab(k)), 'FontSize', 8.5);
    else
        text(tk+0.03, ipk_lab(k)-3.5, sprintf('%s: %.1f A', lbls{k}, ipk_lab(k)), 'FontSize', 8.5);
    end
end
grid on; xlim([0 1.55]); ylim([0 55]);
xlabel('短路后时间 t / ms'); ylabel('短路电流 i_{sc} / A');
title('(a) 本课题电机 (L_s = 8.5 mH, di/dt \approx 36 A/ms)');

subplot(1,2,2);
plot(t_q3*1e3, i_ev, 'k-', 'LineWidth', 1.8); hold on;
yline(I_oc_hw, 'b--', '比较器阈值 18 A', 'LineWidth', 1.2);
yline(100, 'r:', 'MOSFET 脉冲耐流极限 ~100 A', 'LineWidth', 1.3);
for k = 1:3
    tk = (t_th_ev + delays(k))*1e3;
    plot(tk, ipk_ev(k), mk{k}, 'MarkerFaceColor', cols{k}, 'MarkerEdgeColor', 'k', 'MarkerSize', 7);
    if k == 3
        text(tk-0.04, ipk_ev(k)+8, sprintf('%s: %.1f A', lbls{k}, ipk_ev(k)), 'FontSize', 8.5, 'HorizontalAlignment', 'right');
    elseif k == 2
        text(tk+0.03, ipk_ev(k)+10, sprintf('%s: %.1f A', lbls{k}, ipk_ev(k)), 'FontSize', 8.5);
    else
        text(tk+0.03, ipk_ev(k)-12, sprintf('%s: %.1f A', lbls{k}, ipk_ev(k)), 'FontSize', 8.5);
    end
end
grid on; xlim([0 1.2]); ylim([0 340]);
xlabel('短路后时间 t / ms'); ylabel('短路电流 i_{sc} / A');
title('(b) 典型伺服/电驱低电感电机 (L_s = 1.0 mH, di/dt \approx 311 A/ms)');

exportgraphics(f3, fullfile(fig_dir, 'L19_Q3_HW_vs_SW_OC.png'), 'Resolution', 240);
export_vector_fig(f3, fullfile(fig_dir, 'L19_Q3_HW_vs_SW_OC.pdf'));
copyfile(fullfile(fig_dir, 'L19_Q3_HW_vs_SW_OC.png'), fullfile(art_dir, 'L19_Q3_HW_vs_SW_OC.png'));
close(f3);

fprintf('\n=== E3 三大深度实验全部完成并导出图像 ===\n');

function [th_deg, wm_arr] = run_align_sim(th0_deg, two_stage, t_arr, I_al, pn, psi_f, J, B)
    dt = t_arr(2) - t_arr(1);
    N  = numel(t_arr);
    th_e = th0_deg * pi / 180;
    wm   = 0;
    th_deg = zeros(N,1); wm_arr = zeros(N,1);
    for k = 1:N
        th_deg(k) = th_e * 180 / pi;
        wm_arr(k) = wm;
        if two_stage && t_arr(k) < 0.040
            th_cmd = pi / 2; % 第一段: 90° 踢出死点
        else
            th_cmd = 0;      % 第二段 / 单段: 0° 锁零
        end
        % 电磁转矩 Te = 1.5 * pn * psi_f * I_al * sin(th_cmd - th_e)
        Te = 1.5 * pn * psi_f * I_al * sin(th_cmd - th_e);
        dwm = (Te - B * wm) / J;
        wm   = wm + dwm * dt;
        th_e = th_e + pn * wm * dt;
    end
end
