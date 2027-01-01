%% E4 (L20) Embedded Coder ANSI C 代码生成 + 闭环 MIL vs SIL 数值等价性验收
cd(fileparts(mfilename('fullpath')));
pmsm_params_e3_safety;

if exist('C:\mingw64', 'dir')
    setenv('MW_MINGW64_LOC', 'C:\mingw64');
    setenv('PATH', ['C:\mingw64\bin;' getenv('PATH')]);
end

proj_root = fileparts(pwd);
mdl_dir   = fullfile(proj_root, 'models');
cg_dir    = fullfile(proj_root, 'codegen');
ert_dir   = fullfile(cg_dir, 'FOC_Controller_STM32G4_ert_rtw');
fig_dir   = fullfile(proj_root, 'reports', 'latex', 'figures');
art_dir   = 'C:\Users\WangCheng\.gemini\antigravity\brain\67a6b7f9-1f8a-45a3-bc1d-e67d539cc4ac';
if ~exist(cg_dir, 'dir'),  mkdir(cg_dir);  end
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
addpath(mdl_dir);
addpath(cg_dir);

Simulink.fileGenControl('set', 'CacheFolder', cg_dir, 'CodeGenFolder', cg_dir, 'createDir', true);

set_param(0, 'ErrorIfLoadNewModel', 'off');
ctrl_name = 'FOC_Controller_STM32G4';
top_name  = 'L20_STM32G4_SIL_Verification';
sil_name  = 'L20_STM32G4_SIL_CompiledC';
if ~bdIsLoaded(ctrl_name), load_system(fullfile(mdl_dir, [ctrl_name '.slx'])); end
if ~bdIsLoaded(top_name),  load_system(fullfile(mdl_dir, [top_name '.slx']));  end

%% =========================================================================
%  步骤 1: Embedded Coder (ert.tlc, ARM Cortex-M) 生成独立 STM32G4 ANSI C 代码
%  =========================================================================
fprintf('\n[1/5] 使用 Embedded Coder (ert.tlc, ARM Cortex-M) 生成 STM32G4 ANSI C 代码...\n');
set_param(ctrl_name, 'GenCodeOnly', 'on');
save_system(ctrl_name);
rtwbuild(ctrl_name);

c_file = fullfile(ert_dir, [ctrl_name '.c']);
h_file = fullfile(ert_dir, [ctrl_name '.h']);
c_lines = numel(splitlines(fileread(c_file)));
h_lines = numel(splitlines(fileread(h_file)));
c_info  = dir(c_file);
h_info  = dir(h_file);
fprintf('  代码生成成功! %s (%d 行, %.1f KB) | %s (%d 行, %.1f KB)\n', ...
    [ctrl_name '.c'], c_lines, c_info.bytes/1024, [ctrl_name '.h'], h_lines, h_info.bytes/1024);

%% =========================================================================
%  步骤 2: 使用 MinGW64 gcc 编译生成的 C 代码为原生 SIL S-Function 并统计 RAM/Flash 占用
%  =========================================================================
fprintf('\n[2/5] 使用 MinGW64 gcc 编译 %s.c 为闭环 SIL 可执行模块 (.mexw64)...\n', ctrl_name);
sfun_src = fullfile(cg_dir, 'FOC_Controller_STM32G4_sil_sfun.c');
mex('-silent', ['-I' ert_dir], '-outdir', cg_dir, sfun_src, c_file);

% 同步用 gcc -O2 -c + size 统计纯算法目标文件 (.text 代码段 / .bss 静态 RAM 占用)
obj_out = fullfile(cg_dir, [ctrl_name '_O2.o']);
[st_gcc, ~] = system(sprintf('gcc -O2 -c -I"%s" "%s" -o "%s"', ert_dir, c_file, obj_out));
if st_gcc == 0
    [~, sz_txt] = system(sprintf('size "%s"', obj_out));
    fprintf('  纯算法目标文件 (-O2 优化) 内存占用:\n%s\n', strtrim(sz_txt));
end

%% =========================================================================
%  步骤 3: 运行闭环 MIL (Simulink 模型参考) 基准仿真
%  =========================================================================
fprintf('[3/5] 运行闭环 MIL (Simulink 模型, 0~0.20 s 正常上电 + 110 ms 突加 2 N·m)...\n');
assignin('base', 'fault_ov_time', 10.0);
assignin('base', 'fault_oc_time', 10.0);
t0 = tic;
out_mil = sim(top_name, 'StopTime', '0.20');
t_mil_wall = toc(t0);

%% =========================================================================
%  步骤 4: 构建并运行闭环 SIL (将 Controller_REF 替换为编译后的 C 代码 S-Function!)
%  =========================================================================
fprintf('[4/5] 构建闭环 SIL 模型 (运行编译后的 %s.c) 并执行 0~0.20 s 闭环验证...\n', ctrl_name);
if bdIsLoaded(sil_name), close_system(sil_name, 0); end
sil_file = fullfile(cg_dir, [sil_name '.slx']);
if exist(sil_file, 'file'), delete(sil_file); end
save_system(top_name, sil_file);
load_system(sil_file);

% 记录 Controller_REF 全部输入/输出连接, 原地替换为编译好的 C 代码 S-Function
ref_blk = [sil_name '/Controller_REF'];
ph_old  = get_param(ref_blk, 'PortHandles');
pos_old = get_param(ref_blk, 'Position');

src_ports = zeros(1, numel(ph_old.Inport));
for k = 1:numel(ph_old.Inport)
    lh = get_param(ph_old.Inport(k), 'Line');
    src_ports(k) = get_param(lh, 'SrcPortHandle');
    delete_line(lh);
end
dst_ports_cell = cell(1, numel(ph_old.Outport));
for k = 1:numel(ph_old.Outport)
    lh = get_param(ph_old.Outport(k), 'Line');
    dst_ports_cell{k} = get_param(lh, 'DstPortHandle');
    delete_line(lh);
end
delete_block(ref_blk);

sfun_blk = [sil_name '/Controller_SIL_C'];
add_block('simulink/User-Defined Functions/S-Function', sfun_blk, ...
    'FunctionName', 'FOC_Controller_STM32G4_sil_sfun', ...
    'Position', pos_old, 'BackgroundColor', '[0.90 1.00 0.90]');
ph_new = get_param(sfun_blk, 'PortHandles');
for k = 1:numel(src_ports)
    add_line(sil_name, src_ports(k), ph_new.Inport(k), 'autorouting', 'on');
end
for k = 1:numel(dst_ports_cell)
    for d = dst_ports_cell{k}'
        add_line(sil_name, ph_new.Outport(k), d, 'autorouting', 'on');
    end
end
save_system(sil_name, sil_file);

clear FOC_Controller_STM32G4_sil_sfun;
t1 = tic;
out_sil = sim(sil_name, 'StopTime', '0.20');
t_sil_wall = toc(t1);

%% =========================================================================
%  步骤 5: SIL 模式下注入 130 ms 母线过压故障 (410 V), 验证编译 C 代码安全状态机
%  =========================================================================
fprintf('[5/5] 在 SIL (编译 C 代码) 模式下注入 130 ms 母线过压 (311 -> 410 V)...\n');
clear FOC_Controller_STM32G4_sil_sfun;
assignin('base', 'fault_ov_time', 0.130);
assignin('base', 'fault_ov_val',  410.0);
out_sil_ov = sim(sil_name, 'StopTime', '0.20');
assignin('base', 'fault_ov_time', 10.0);

%% =========================================================================
%  数值等价性量化比对 (按 10 kHz 控制器离散节拍精确对齐)
%  =========================================================================
get_sig = @(o, idx) o.yout.getElement(idx).Values;

n_mil   = get_sig(out_mil, 2);   n_sil   = get_sig(out_sil, 2);
idq_mil = get_sig(out_mil, 7);   idq_sil = get_sig(out_sil, 7);
ual_mil = get_sig(out_mil, 8);   ual_sil = get_sig(out_sil, 8);
saf_mil = get_sig(out_mil, 9);
saf_sil = get_sig(out_sil, 9);
saf_ov  = get_sig(out_sil_ov, 9);
n_ov    = get_sig(out_sil_ov, 2);

t_grid = idq_mil.Time;
n_m_g  = interp1(n_mil.Time, double(n_mil.Data), t_grid, 'linear', 'extrap');
n_s_g  = interp1(n_sil.Time, double(n_sil.Data), t_grid, 'linear', 'extrap');
id_m_g = double(idq_mil.Data(:,1)); id_s_g = interp1(idq_sil.Time, double(idq_sil.Data(:,1)), t_grid, 'nearest', 'extrap');
iq_m_g = double(idq_mil.Data(:,2)); iq_s_g = interp1(idq_sil.Time, double(idq_sil.Data(:,2)), t_grid, 'nearest', 'extrap');
ua_m_g = double(ual_mil.Data(:,1)); ua_s_g = interp1(ual_sil.Time, double(ual_sil.Data(:,1)), t_grid, 'nearest', 'extrap');

err_n  = n_s_g - n_m_g;
err_id = id_s_g - id_m_g;
err_iq = iq_s_g - iq_m_g;
err_ua = ua_s_g - ua_m_g;

st_m = double(saf_mil.Data(:,1));
st_s = interp1(saf_sil.Time, double(saf_sil.Data(:,1)), saf_mil.Time, 'nearest', 'extrap');
st_mismatch = sum(abs(st_s - st_m) > 0.5);

id_align_sil = mean(id_s_g(t_grid >= 0.025 & t_grid <= 0.044));
n_ss_sil     = mean(n_s_g(t_grid >= 0.170));
ov_code_sil  = max(double(saf_ov.Data(:,3)));
ov_state_sil = max(double(saf_ov.Data(:,1)));

fprintf('\n=== E4 (L20) STM32G4 Embedded Coder C 代码生成 + MIL vs SIL 闭环验收 ===\n');
fprintf('  仿真耗时: MIL=%.2f s | SIL(编译 C 代码闭环)=%.2f s\n', t_mil_wall, t_sil_wall);
fprintf('  SIL 正常上电: ALIGN 段 id 均值=%.2f A | 稳态转速=%.1f r/min | 状态机跳变不一致点数=%d\n', ...
    id_align_sil, n_ss_sil, st_mismatch);
fprintf('  [MIL vs SIL 等价性误差]\n');
fprintf('    转速最大绝对误差   max|Δn|      = %.3e r/min (RMS = %.3e r/min)\n', max(abs(err_n)),  rms(err_n));
fprintf('    d轴电流最大误差    max|Δid|     = %.3e A     (RMS = %.3e A)\n',     max(abs(err_id)), rms(err_id));
fprintf('    q轴电流最大误差    max|Δiq|     = %.3e A     (RMS = %.3e A)\n',     max(abs(err_iq)), rms(err_iq));
fprintf('    电压指令最大误差   max|Δu_alpha|= %.3e V     (RMS = %.3e V)\n',     max(abs(err_ua)), rms(err_ua));
fprintf('  [SIL 过压故障注入] 130 ms 410 V -> state_id=%.0f (FAULT_SAFE), fault_code=%.0f, 末速=%.1f r/min\n', ...
    ov_state_sil, ov_code_sil, double(n_ov.Data(end)));

%% =========================================================================
%  导出 4 子图 MIL vs SIL 数值等价性验收图
%  =========================================================================
f = figure('Position', [80 80 1120 720], 'Color', 'w', 'Visible', 'off');

subplot(2,2,1);
plot(t_grid*1e3, n_m_g, 'b-', 'LineWidth', 2.0); hold on;
plot(t_grid*1e3, n_s_g, 'r--', 'LineWidth', 1.4);
plot(n_ov.Time*1e3, double(n_ov.Data), 'k:', 'LineWidth', 1.6);
xline(50, 'Color', [0.5 0.5 0.5], 'LineStyle', ':');
xline(110, 'Color', [0.5 0.5 0.5], 'LineStyle', ':');
xline(130, 'Color', [0.7 0.2 0.2], 'LineStyle', ':');
grid on; xlim([0 200]); ylim([-350 1450]);
xlabel('时间 t / ms'); ylabel('转速 n / (r/min)');
title('(a) 闭环转速对比: MIL 模型 vs SIL 编译 C 代码');
legend('MIL (Simulink 模型)', 'SIL (STM32G4 C 代码)', 'SIL + 130 ms 过压保护', 'Location', 'southeast', 'FontSize', 8.5);

subplot(2,2,2);
plot(t_grid*1e3, err_n, 'k-', 'LineWidth', 1.3);
grid on; xlim([0 200]);
xlabel('时间 t / ms'); ylabel('\Delta n = n_{SIL} - n_{MIL} / (r/min)');
title(sprintf('(b) 闭环转速 SIL-MIL 数值误差 (max = %.2e r/min)', max(abs(err_n))));

subplot(2,2,3);
plot(t_grid*1e3, id_m_g, 'b-', 'LineWidth', 1.8); hold on;
plot(t_grid*1e3, id_s_g, 'c--', 'LineWidth', 1.3);
plot(t_grid*1e3, iq_m_g, 'k-', 'LineWidth', 1.8);
plot(t_grid*1e3, iq_s_g, 'r--', 'LineWidth', 1.3);
grid on; xlim([0 200]); ylim([-2 17]);
xlabel('时间 t / ms'); ylabel('d/q 电流 / A');
title('(c) 预定位 (3 A) 与起动/加载阶段 d/q 电流 MIL vs SIL 重合度');
legend('i_d (MIL)', 'i_d (SIL C)', 'i_q (MIL)', 'i_q (SIL C)', 'Location', 'northeast', 'FontSize', 8.5);

subplot(2,2,4);
plot(t_grid*1e3, err_iq, 'r-', 'LineWidth', 1.2); hold on;
plot(t_grid*1e3, err_id, 'b-', 'LineWidth', 1.0);
grid on; xlim([0 200]);
xlabel('时间 t / ms'); ylabel('电流误差 \Delta i_{d,q} / A');
title(sprintf('(d) 电流环 SIL-MIL 误差 (max|\\Delta i_q|=%.2e A, max|\\Delta i_d|=%.2e A)', max(abs(err_iq)), max(abs(err_id))));
legend('\Delta i_q (SIL - MIL)', '\Delta i_d (SIL - MIL)', 'Location', 'northeast', 'FontSize', 8.5);

out_png = fullfile(fig_dir, 'L20_STM32G4_SIL_Verification.png');
exportgraphics(f, out_png, 'Resolution', 240);
export_vector_fig(f, strrep(out_png, '.png', '.pdf'));
copyfile(out_png, fullfile(art_dir, 'L20_STM32G4_SIL_Verification.png'));
close(f);
fprintf('\n已导出 E4 MIL/SIL 对比图: %s\n', out_png);
