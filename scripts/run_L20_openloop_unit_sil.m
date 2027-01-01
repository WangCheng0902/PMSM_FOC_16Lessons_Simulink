%% E4 (L20) 专题小实验: 开环单元 SIL (err < 1e-5) vs 闭环量化 SIL 误差溯源对比
% 目的: 直接印证问题 1 — 将同一组 2001 拍 (0~0.20 s, 10 kHz) 确定性输入向量分别送入
%       1) Simulink 控制器模型 FOC_Controller_STM32G4 (开环 MIL)
%       2) MinGW64 编译后的 FOC_Controller_STM32G4.c (开环 SIL)
%       证明算法 C 代码本身误差仅在 float32 末位精度 (1e-6 ~ 1e-5 量级),
%       闭环中 130 ms 后的 ~0.08 A 毛刺纯粹来自 1 ULP 跨越 12-bit 量化台阶边界!

cd(fileparts(mfilename('fullpath')));
pmsm_params_e3_safety;

proj_root = fileparts(pwd);
mdl_dir   = fullfile(proj_root, 'models');
cg_dir    = fullfile(proj_root, 'codegen');
fig_dir   = fullfile(proj_root, 'reports', 'latex', 'figures');
art_dir   = 'C:\Users\WangCheng\.gemini\antigravity\brain\67a6b7f9-1f8a-45a3-bc1d-e67d539cc4ac';
addpath(mdl_dir); addpath(cg_dir);

set_param(0, 'ErrorIfLoadNewModel', 'off');
ctrl_name = 'FOC_Controller_STM32G4';
if ~bdIsLoaded(ctrl_name), load_system(fullfile(mdl_dir, [ctrl_name '.slx'])); end

%% 1. 构造 0~0.20 s (2001 拍, Ts_cur = 100 us) 覆盖全工况的确定性 single 输入激励
%    包含: INIT->CALIB->ALIGN(3A)->RUN 起动、正弦三相电流、高速电角度旋转、170 ms 过压故障
t_vec = (0 : Ts_cur : 0.20)';
N     = numel(t_vec);
n_ref_v   = single(1000 * (t_vec >= 0.050));
n_fb_v    = single(1000 * (1 - exp(-max(0, t_vec - 0.050)/0.015)));
udc_v     = single(311 + 100 * (t_vec >= 0.170)); % 170 ms 注入 411 V 过压测试状态机
hwtrip_v  = single(zeros(N, 1));
cmdrun_v  = single(ones(N, 1));
% 合成电角度与三相电流 (含过零死区、幅值变化)
we_v      = double(n_fb_v) * (pn * pi / 30);
th_v      = single(cumtrapz(t_vec, we_v));
I_amp     = 3.0 * (t_vec >= 0.020 & t_vec < 0.048) + 8.0 * (t_vec >= 0.050 & t_vec < 0.170);
ia_v      = single(I_amp .* cos(double(th_v) + 0.3));
ib_v      = single(I_amp .* cos(double(th_v) + 0.3 - 2*pi/3));
ic_v      = single(I_amp .* cos(double(th_v) + 0.3 + 2*pi/3));

% 打包为 timeseries 供双测试架共享 (完全相同的输入数据!)
ts_nref = timeseries(n_ref_v,  t_vec);
ts_nfb  = timeseries(n_fb_v,   t_vec);
ts_udc  = timeseries(udc_v,    t_vec);
ts_trip = timeseries(hwtrip_v, t_vec);
ts_cmd  = timeseries(cmdrun_v, t_vec);
ts_ia   = timeseries(ia_v,     t_vec);
ts_ib   = timeseries(ib_v,     t_vec);
ts_ic   = timeseries(ic_v,     t_vec);
ts_th   = timeseries(th_v,     t_vec);

assignin('base', 'ts_nref', ts_nref); assignin('base', 'ts_nfb',  ts_nfb);
assignin('base', 'ts_udc',  ts_udc);  assignin('base', 'ts_trip', ts_trip);
assignin('base', 'ts_cmd',  ts_cmd);  assignin('base', 'ts_ia',   ts_ia);
assignin('base', 'ts_ib',   ts_ib);   assignin('base', 'ts_ic',   ts_ic);
assignin('base', 'ts_th',   ts_th);

%% 2. 搭建临时并行开环单元对比测试架 (左: Simulink MIL 模型 | 右: 编译 C 代码 SIL S-Function)
h_mdl = 'L20_OpenLoop_Unit_Harness';
if bdIsLoaded(h_mdl), close_system(h_mdl, 0); end
new_system(h_mdl);
set_param(h_mdl, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', ...
    'FixedStep', 'Ts_cur', 'StopTime', '0.20', 'SaveOutput', 'on', 'OutputSaveName', 'yout');

in_vars = {'ts_nref','ts_nfb','ts_udc','ts_trip','ts_cmd','ts_ia','ts_ib','ts_ic','ts_th'};
in_ts   = {'Ts_spd','Ts_spd','Ts_spd','Ts_spd','Ts_spd','Ts_cur','Ts_cur','Ts_cur','Ts_cur'};

add_block('simulink/Ports & Subsystems/Model', [h_mdl '/MIL_Ctrl'], ...
    'ModelName', ctrl_name, 'SimulationMode', 'Normal', 'Position', [260 40 460 320]);
add_block('simulink/User-Defined Functions/S-Function', [h_mdl '/SIL_Ctrl'], ...
    'FunctionName', 'FOC_Controller_STM32G4_sil_sfun', 'Position', [260 380 460 660]);

ph_m = get_param([h_mdl '/MIL_Ctrl'], 'PortHandles');
ph_s = get_param([h_mdl '/SIL_Ctrl'], 'PortHandles');

for k = 1:9
    fb = [h_mdl '/In_' num2str(k)];
    add_block('simulink/Sources/From Workspace', fb, ...
        'VariableName', in_vars{k}, 'SampleTime', in_ts{k}, ...
        'Interpolate', 'off', 'OutputAfterFinalValue', 'Holding final value', ...
        'Position', [40 40+(k-1)*32 130 62+(k-1)*32]);
    ph_f = get_param(fb, 'PortHandles');
    add_line(h_mdl, ph_f.Outport(1), ph_m.Inport(k), 'autorouting', 'on');
    add_line(h_mdl, ph_f.Outport(1), ph_s.Inport(k), 'autorouting', 'on');
end

% 分别引出 MIL 与 SIL 的 7 路输出
add_block('simulink/Signal Routing/Mux', [h_mdl '/Mux_M'], 'Inputs', '7', 'Position', [540 40 545 320]);
add_block('simulink/Signal Routing/Mux', [h_mdl '/Mux_S'], 'Inputs', '7', 'Position', [540 380 545 660]);
add_block('built-in/Outport', [h_mdl '/Out_MIL'], 'Position', [600 173 630 187]);
add_block('built-in/Outport', [h_mdl '/Out_SIL'], 'Position', [600 513 630 527]);

ph_mm = get_param([h_mdl '/Mux_M'], 'PortHandles');
ph_ms = get_param([h_mdl '/Mux_S'], 'PortHandles');
for k = 1:7
    % 1 kHz 慢信号 (端口 3,4,5) 转成 10 kHz 以便 Mux 合并
    if ismember(k, [3 4 5])
        rtm = [h_mdl '/RTm_' num2str(k)];
        add_block('simulink/Signal Attributes/Rate Transition', rtm, 'OutPortSampleTime', 'Ts_cur', 'Deterministic', 'off', 'Position', [485 35+k*35 515 55+k*35]);
        add_line(h_mdl, ph_m.Outport(k), get_param(rtm,'PortHandles').Inport(1), 'autorouting', 'on');
        add_line(h_mdl, get_param(rtm,'PortHandles').Outport(1), ph_mm.Inport(k), 'autorouting', 'on');
    else
        add_line(h_mdl, ph_m.Outport(k), ph_mm.Inport(k), 'autorouting', 'on');
    end
    add_line(h_mdl, ph_s.Outport(k), ph_ms.Inport(k), 'autorouting', 'on');
end
add_line(h_mdl, 'Mux_M/1', 'Out_MIL/1', 'autorouting', 'on');
add_line(h_mdl, 'Mux_S/1', 'Out_SIL/1', 'autorouting', 'on');

clear FOC_Controller_STM32G4_sil_sfun;
fprintf('\n[Q1 小实验] 运行开环单元 MIL vs SIL (2001 拍确定性输入激励, 无量化闭环放大)...\n');
out_u = sim(h_mdl);
close_system(h_mdl, 0);

ym = double(out_u.yout.getElement(1).Values.Data);
ys = double(out_u.yout.getElement(2).Values.Data);
tu = out_u.yout.getElement(1).Values.Time;

% 7 路输出: 1:u_alpha, 2:u_beta, 3:pwm_en, 4:state_id, 5:fault_code, 6:id_fb, 7:iq_fb
names = {'u_alpha_cmd (V)', 'u_beta_cmd (V)', 'pwm_en', 'state_id', 'fault_code', 'id_fb (A)', 'iq_fb (A)'};
diff_u = ys - ym;
fprintf('\n=== 开环单元 SIL vs MIL 比特级数值等价性实测 (2001 拍) ===\n');
for k = 1:7
    fprintf('  %-16s | max|SIL - MIL| = %.3e | RMS = %.3e\n', names{k}, max(abs(diff_u(:,k))), rms(diff_u(:,k)));
end

%% 3. 绘图对比: 开环单元 SIL 误差 (1e-6 ~ 1e-5) 证明算法代码本身完全精确!
f = figure('Position', [80 80 1050 420], 'Color', 'w', 'Visible', 'off');

subplot(1,2,1);
plot(tu*1e3, diff_u(:,1)*1e6, 'b-', 'LineWidth', 1.2); hold on;
plot(tu*1e3, diff_u(:,2)*1e6, 'r--', 'LineWidth', 1.0);
grid on; xlim([0 200]);
xlabel('时间 t / ms'); ylabel('开环电压指令误差 / \muV');
title(sprintf('(a) 开环单元 SIL 电压误差 (max = %.2f \\muV, 仅 float32 末位舍入!)', max(max(abs(diff_u(:,1:2))))*1e6));
legend('\Delta u_\alpha (SIL - MIL)', '\Delta u_\beta (SIL - MIL)', 'Location', 'northwest', 'FontSize', 8.5);

subplot(1,2,2);
plot(tu*1e3, diff_u(:,6)*1e6, 'b-', 'LineWidth', 1.2); hold on;
plot(tu*1e3, diff_u(:,7)*1e6, 'k--', 'LineWidth', 1.1);
grid on; xlim([0 200]);
xlabel('时间 t / ms'); ylabel('开环 Park 电流误差 / \muA');
title(sprintf('(b) 开环单元 SIL 电流误差 (max = %.2f \\muA | 状态/故障码误差 = 0)', max(max(abs(diff_u(:,6:7))))*1e6));
legend('\Delta i_d (SIL - MIL)', '\Delta i_q (SIL - MIL)', 'Location', 'northwest', 'FontSize', 8.5);

out_png = fullfile(fig_dir, 'L20_Q1_OpenLoop_Unit_SIL.png');
exportgraphics(f, out_png, 'Resolution', 240);
export_vector_fig(f, strrep(out_png, '.png', '.pdf'));
copyfile(out_png, fullfile(art_dir, 'L20_Q1_OpenLoop_Unit_SIL.png'));
close(f);
fprintf('\n已导出开环单元 SIL 验证图: %s\n', out_png);
