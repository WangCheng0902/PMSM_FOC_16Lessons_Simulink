%% Export Lesson 10 Pure Monochrome B&W Vector PDF Figures
% 1. L10_Decoupled_vs_PI_BW.pdf: Simulink L10 (PI + FF) vs L09 (Pure PI) at 1000 rpm
% 2. L10_Extra_FF_BW.pdf: Extra Exp A (Parameter Mismatch) & Exp B (High Speed 2000 rpm)

pmsm_params;
out_dir = fullfile(pwd, 'reports', 'figures');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% ===== Figure 1: Main Simulink Comparison (L10 vs L09 at 1000 rpm) =====
sim09 = sim('L09_Current_Loop_PI', 'ReturnWorkspaceOutputs', 'on');
sim10 = sim('L10_Current_Loop_Decoupled', 'ReturnWorkspaceOutputs', 'on');

t09 = sim09.tout * 1e3; % ms
iq_ref_09 = sim09.yout{1}.Values.Data;
idq_09    = sim09.yout{2}.Values.Data;
udq_09    = sim09.yout{3}.Values.Data;
id_09 = idq_09(:,1); iq_09 = idq_09(:,2);
ud_09 = udq_09(:,1); uq_09 = udq_09(:,2);

t10 = sim10.tout * 1e3; % ms
iq_ref_10 = sim10.yout{1}.Values.Data;
idq_10    = sim10.yout{2}.Values.Data;
udq_10    = sim10.yout{3}.Values.Data;
id_10 = idq_10(:,1); iq_10 = idq_10(:,2);
ud_10 = udq_10(:,1); uq_10 = udq_10(:,2);

fprintf('[L09 vs L10 Main Sim Verification]\n');
fprintf('  L09: init_iq_min=%.3f A, step_iq_max=%.4f A, id_max=%.4f A, ud_end=%.3f V, uq_end=%.3f V\n', ...
    min(iq_09(t09<10)), max(iq_09(t09>=10 & t09<35)), max(abs(id_09(t09>=10 & t09<35))), ud_09(end), uq_09(end));
fprintf('  L10: init_iq_min=%.4f A, step_iq_max=%.4f A, id_max=%.4e A, ud_end=%.3f V, uq_end=%.3f V\n', ...
    min(iq_10(t10<10)), max(iq_10(t10>=10 & t10<35)), max(abs(id_10)), ud_10(end), uq_10(end));

% Sample marker indices
idx09 = round(linspace(1, length(t09), 18));
idx10 = round(linspace(1, length(t10), 18));

f1 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 13.5]);

% (a) iq tracking
ax1 = subplot(3,1,1);
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax1, 'on'); grid(ax1, 'on');
plot(ax1, t10, iq_ref_10, 'k:', 'LineWidth', 1.1);
plot(ax1, t09, iq_09, 'k--', 'LineWidth', 1.1, 'Marker', 'o', 'MarkerIndices', idx09, ...
    'MarkerSize', 3.8, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
plot(ax1, t10, iq_10, 'k-', 'LineWidth', 1.4);
xlim(ax1, [0 60]); ylim(ax1, [-6.0 6.5]);
ylabel(ax1, 'q 轴电流 i_q (A)', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
title(ax1, '(a) q 轴电流阶跃跟踪与 0~10 ms 反电势冲击抑制对比 (1000 r/min)', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
lg1 = legend(ax1, {'指令 i_q^*', '纯 PI (L09)', 'PI + 前馈解耦 (L10)'}, ...
    'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.5, 'Box', 'on', 'EdgeColor', 'k');
lg1.Color = 'w';

% (b) id decoupling
ax2 = subplot(3,1,2);
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax2, 'on'); grid(ax2, 'on');
plot(ax2, t09, id_09, 'k--', 'LineWidth', 1.1, 'Marker', 's', 'MarkerIndices', idx09, ...
    'MarkerSize', 3.8, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
plot(ax2, t10, id_10, 'k-', 'LineWidth', 1.4);
xlim(ax2, [0 60]); ylim(ax2, [-1.0 1.6]);
ylabel(ax2, 'd 轴电流 i_d (A)', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
title(ax2, '(b) d 轴交叉耦合串扰抑制对比 (指令 i_d^* = 0 A)', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
lg2 = legend(ax2, {'纯 PI (L09, 峰值 +1.25 A)', 'PI + 前馈解耦 (L10, 0.00 A)'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.5, 'Box', 'on', 'EdgeColor', 'k');
lg2.Color = 'w';

% (c) output voltages ud_ref, uq_ref
ax3 = subplot(3,1,3);
set(ax3, 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax3, 'on'); grid(ax3, 'on');
plot(ax3, t09, uq_09, 'k--', 'LineWidth', 1.1, 'Marker', '^', 'MarkerIndices', idx09, ...
    'MarkerSize', 3.8, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
plot(ax3, t10, uq_10, 'k-', 'LineWidth', 1.4);
plot(ax3, t09, ud_09, 'k-.', 'LineWidth', 1.0);
plot(ax3, t10, ud_10, 'k-', 'LineWidth', 1.1, 'Marker', 'd', 'MarkerIndices', idx10, ...
    'MarkerSize', 3.6, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
xlim(ax3, [0 60]); ylim(ax3, [-35 145]);
xlabel(ax3, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
ylabel(ax3, '指令电压 (V)', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
title(ax3, '(c) 控制器输出电压 u_q^* 与 u_d^* 瞬态建立对比', 'FontName', 'SimSun', 'FontSize', 10, 'Color', 'k');
lg3 = legend(ax3, {'u_q^* (纯 PI)', 'u_q^* (前馈解耦)', 'u_d^* (纯 PI)', 'u_d^* (前馈解耦)'}, ...
    'Location', 'northeast', 'NumColumns', 2, 'FontName', 'SimSun', 'FontSize', 8.5, 'Box', 'on', 'EdgeColor', 'k');
lg3.Color = 'w';

exportgraphics(f1, fullfile(out_dir, 'L10_Decoupled_vs_PI_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f1);

%% ===== Figure 2: Extra Experiments A (Mismatch) & B (2000 rpm High Speed) =====
opts = odeset('MaxStep', 5e-5, 'RelTol', 1e-6);
run_case = @(n_rpm, Ld_real, Lq_real, psif_real, ff_en) ode45(@(t,x) ...
    curr_loop_ode_bw(t, x, n_rpm, Rs, Ld_real, Lq_real, psif_real, ...
                     Ld, Lq, psi_f, pn, Kp_id, Ki_id, Kp_iq, Ki_iq, U_max, ff_en), ...
    [0 0.06], [0;0;0;0], opts);

[tA0, xA0] = run_case(1000, Ld, Lq, psi_f, 0);
[tA1, xA1] = run_case(1000, 0.75*Ld, 0.75*Lq, 0.90*psi_f, 1);
[tA2, xA2] = run_case(1000, Ld, Lq, psi_f, 1);

[tB0, xB0] = run_case(2000, Ld, Lq, psi_f, 0);
[tB1, xB1] = run_case(2000, Ld, Lq, psi_f, 1);

% Print signed peaks for exactness
[~, iA1_id] = max(abs(xA1(tA1>=0.01 & tA1<0.035, 1)));
segA1 = xA1(tA1>=0.01 & tA1<0.035, 1);
signed_A1_id = segA1(iA1_id);
fprintf('[Extra Exp Exact Signed Peaks]\n');
fprintf('  ExpA mismatch: init_iq=+%.3f A, step_id=%.4f A, end_iq=%.4f A\n', ...
    max(xA1(tA1<0.01,2)), signed_A1_id, xA1(end,2));
fprintf('  ExpB 2000rpm PurePI: init_iq=%.3f A, step_id=+%.4f A\n', ...
    min(xB0(tB0<0.01,2)), max(xB0(tB0>=0.01 & tB0<0.035, 1)));
fprintf('  ExpB 2000rpm FF:     init_iq=%.4f A, step_id=%.4e A\n', ...
    min(xB1(tB1<0.01,2)), max(abs(xB1(:,1))));

iA0 = round(linspace(1, length(tA0), 14));
iA1 = round(linspace(1, length(tA1), 14));
iB0 = round(linspace(1, length(tB0), 14));

f2 = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [2 2 16.0 11.2]);

% (a) Exp A iq
ax21 = subplot(2,2,1);
set(ax21, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax21, 'on'); grid(ax21, 'on');
plot(ax21, tA0*1e3, xA0(:,2), 'k--', 'LineWidth', 1.0, 'Marker', 'o', 'MarkerIndices', iA0, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax21, tA1*1e3, xA1(:,2), 'k-.', 'LineWidth', 1.2, 'Marker', '^', 'MarkerIndices', iA1, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax21, tA2*1e3, xA2(:,2), 'k-',  'LineWidth', 1.3);
xlim(ax21, [0 60]); ylim(ax21, [-6.0 6.5]);
ylabel(ax21, 'i_q (A)', 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Color', 'k');
title(ax21, '(a) 实验A: 参数失配对 i_q 跟踪影响', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg21 = legend(ax21, {'纯 PI', '失配前馈', '精确前馈'}, 'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg21.Color = 'w';

% (b) Exp A id
ax22 = subplot(2,2,2);
set(ax22, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax22, 'on'); grid(ax22, 'on');
plot(ax22, tA0*1e3, xA0(:,1), 'k--', 'LineWidth', 1.0, 'Marker', 'o', 'MarkerIndices', iA0, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax22, tA1*1e3, xA1(:,1), 'k-.', 'LineWidth', 1.2, 'Marker', '^', 'MarkerIndices', iA1, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax22, tA2*1e3, xA2(:,1), 'k-',  'LineWidth', 1.3);
xlim(ax22, [0 60]); ylim(ax22, [-1.0 1.6]);
ylabel(ax22, 'i_d (A)', 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Color', 'k');
title(ax22, '(b) 实验A: 参数失配下 i_d 串扰对比', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg22 = legend(ax22, {'纯 PI (+1.25 A)', sprintf('失配前馈 (%.2f A)', signed_A1_id), '精确前馈 (0.00 A)'}, ...
    'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg22.Color = 'w';

% (c) Exp B iq
ax23 = subplot(2,2,3);
set(ax23, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax23, 'on'); grid(ax23, 'on');
plot(ax23, tB0*1e3, xB0(:,2), 'k--', 'LineWidth', 1.1, 'Marker', 's', 'MarkerIndices', iB0, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax23, tB1*1e3, xB1(:,2), 'k-',  'LineWidth', 1.4);
xlim(ax23, [0 60]); ylim(ax23, [-10.0 7.0]);
xlabel(ax23, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax23, 'i_q (A)', 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Color', 'k');
title(ax23, '(c) 实验B (2000 r/min): i_q 负冲对比', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg23 = legend(ax23, {'纯 PI (-8.59 A)', '前馈解耦 (0.00 A)'}, 'Location', 'southeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg23.Color = 'w';

% (d) Exp B id
ax24 = subplot(2,2,4);
set(ax24, 'FontName', 'Times New Roman', 'FontSize', 9, 'Box', 'on', 'LineWidth', 0.8, ...
    'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.2, 'GridLineStyle', ':');
hold(ax24, 'on'); grid(ax24, 'on');
plot(ax24, tB0*1e3, xB0(:,1), 'k--', 'LineWidth', 1.1, 'Marker', 's', 'MarkerIndices', iB0, 'MarkerSize', 3.4, 'MarkerFaceColor', 'w');
plot(ax24, tB1*1e3, xB1(:,1), 'k-',  'LineWidth', 1.4);
xlim(ax24, [0 60]); ylim(ax24, [-1.8 3.2]);
xlabel(ax24, '时间 t (ms)', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
ylabel(ax24, 'i_d (A)', 'FontName', 'Times New Roman', 'FontSize', 9.5, 'Color', 'k');
title(ax24, '(d) 实验B (2000 r/min): i_d 串扰对比', 'FontName', 'SimSun', 'FontSize', 9.5, 'Color', 'k');
lg24 = legend(ax24, {'纯 PI (+2.70 A)', '前馈解耦 (0.00 A)'}, 'Location', 'northeast', 'FontName', 'SimSun', 'FontSize', 8.2, 'EdgeColor', 'k');
lg24.Color = 'w';

exportgraphics(f2, fullfile(out_dir, 'L10_Extra_FF_BW.pdf'), 'ContentType', 'vector', 'BackgroundColor', 'white');
close(f2);
fprintf('Exported L10 B&W vector PDFs successfully!\n');

function dx = curr_loop_ode_bw(t, x, n_rpm, Rs, Ld_r, Lq_r, pf_r, Ld_n, Lq_n, pf_n, pn, Kpd, Kid, Kpq, Kiq, Umax, ff_en)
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
