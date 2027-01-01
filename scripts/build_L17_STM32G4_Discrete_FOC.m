%% E1: 构建 L17_STM32G4_Discrete_FOC.slx (双速离散 single 控制器 + 1.5 Ts 延迟 + 圆形限幅)
% 基于 L15_Full_Switching_FOC_Level5.slx 克隆改造, 不改动 L15 原模型
% 全模型 100% 纯基础 Simulink 模块 (0 个 Fcn 模块)

cd(fileparts(mfilename('fullpath')));
pmsm_params_stm32g4;

set_param(0, 'ErrorIfLoadNewModel', 'off');
src = 'L15_Full_Switching_FOC_Level5';
dst = 'L17_STM32G4_Discrete_FOC';
dst_file = fullfile(fileparts(pwd), 'models', [dst '.slx']);

if bdIsLoaded(dst), close_system(dst, 0); end
if bdIsLoaded(src), close_system(src, 0); end

load_system(fullfile(fileparts(pwd), 'models', [src '.slx']));
save_system(src, dst_file);
close_system(src, 0);
load_system(dst_file);

%% 辅助函数: 用 DiscreteIntegrator 替换 Integrator 并保持所有连线
function replace_with_disc_int(subsys, blk_name, ts_expr, lim_on, ul_expr, ll_expr)
    full_blk = [subsys '/' blk_name];
    pos = get_param(full_blk, 'Position');
    ori = get_param(full_blk, 'Orientation');
    ph = get_param(full_blk, 'PortHandles');
    % 记录上游输出端口与下游输入端口
    in_line = get_param(ph.Inport(1), 'Line');
    src_port = get_param(in_line, 'SrcPortHandle');
    out_line = get_param(ph.Outport(1), 'Line');
    dst_ports = get_param(out_line, 'DstPortHandle');
    delete_line(in_line);
    delete_line(out_line);
    delete_block(full_blk);

    add_block('simulink/Discrete/Discrete-Time Integrator', full_blk, ...
        'Position', pos, 'Orientation', ori, ...
        'IntegratorMethod', 'Integration: Forward Euler', ...
        'gainval', '1.0', ...
        'SampleTime', ts_expr, ...
        'InitialCondition', '0', ...
        'OutDataTypeStr', 'single');
    if lim_on
        set_param(full_blk, 'LimitOutput', 'on', ...
            'UpperSaturationLimit', ul_expr, ...
            'LowerSaturationLimit', ll_expr);
    end
    nph = get_param(full_blk, 'PortHandles');
    add_line(subsys, src_port, nph.Inport(1), 'autorouting', 'on');
    for k = 1:numel(dst_ports)
        if dst_ports(k) ~= -1
            add_line(subsys, nph.Outport(1), dst_ports(k), 'autorouting', 'on');
        end
    end
end

%% 1. 改造 M06_Speed_PI -> 1 kHz 离散 single
sub6 = [dst '/M06_Speed_PI'];
set_param([sub6 '/n_ref_rpm'],    'SampleTime', 'Ts_spd', 'OutDataTypeStr', 'single');
set_param([sub6 '/n_actual_rpm'], 'SampleTime', 'Ts_spd', 'OutDataTypeStr', 'single');
replace_with_disc_int(sub6, 'Int_spd', 'Ts_spd', false, '', '');
set_param([sub6 '/RPM_to_RadS'], 'Gain', 'rpm2rads_g4',    'OutDataTypeStr', 'single');
set_param([sub6 '/Kp_spd'],      'Gain', 'Kp_spd_g4',      'OutDataTypeStr', 'single');
set_param([sub6 '/Ki_spd'],      'Gain', 'single(Ki_spd)', 'OutDataTypeStr', 'single');
set_param([sub6 '/Kb_AW'],       'Gain', 'single(Kb_spd)', 'OutDataTypeStr', 'single');
set_param([sub6 '/Sat_Imax'],    'UpperLimit', 'I_max_g4', 'LowerLimit', '-I_max_g4', 'OutDataTypeStr', 'single');
set_param([sub6 '/Sum_Err'],     'OutDataTypeStr', 'single');
set_param([sub6 '/Sum_AW'],      'OutDataTypeStr', 'single');
set_param([sub6 '/Sum_PI'],      'OutDataTypeStr', 'single');
set_param([sub6 '/Sum_SatDiff'], 'OutDataTypeStr', 'single');

%% 2. 改造 M05_Current_PI_Decoupled -> 10 kHz 离散 single
%    注: 内部 Sat_ud/Sat_uq 放宽至 2*U_max, 真正的圆形/方形限幅移至紧随其后的 Circle_Voltage_Limiter 子系统
sub5 = [dst '/M05_Current_PI_Decoupled'];
in5 = {'id_ref','iq_ref','id_fb','iq_fb','we'};
for k = 1:numel(in5)
    set_param([sub5 '/' in5{k}], 'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
end
replace_with_disc_int(sub5, 'Int_d', 'Ts_cur', true, 'U_max_g4', '-U_max_g4');
replace_with_disc_int(sub5, 'Int_q', 'Ts_cur', true, 'U_max_g4', '-U_max_g4');
set_param([sub5 '/Kp_d'],        'Gain', 'Kp_id_g4',       'OutDataTypeStr', 'single');
set_param([sub5 '/Ki_d'],        'Gain', 'single(Ki_id)',  'OutDataTypeStr', 'single');
set_param([sub5 '/Kp_q'],        'Gain', 'Kp_iq_g4',       'OutDataTypeStr', 'single');
set_param([sub5 '/Ki_q'],        'Gain', 'single(Ki_iq)',  'OutDataTypeStr', 'single');
set_param([sub5 '/Ld_Gain'],     'Gain', 'Ld_g4',          'OutDataTypeStr', 'single');
set_param([sub5 '/Neg_Lq'],      'Gain', '-Lq_g4',         'OutDataTypeStr', 'single');
set_param([sub5 '/Psi_f_Const'], 'Value', 'psi_f_g4',      'OutDataTypeStr', 'single');
set_param([sub5 '/Sat_ud'],      'UpperLimit', 'single(2)*U_max_g4', 'LowerLimit', '-single(2)*U_max_g4', 'OutDataTypeStr', 'single');
set_param([sub5 '/Sat_uq'],      'UpperLimit', 'single(2)*U_max_g4', 'LowerLimit', '-single(2)*U_max_g4', 'OutDataTypeStr', 'single');
for nm = {'Sum_ed','Sum_eq','Sum_psid','Sum_ud','Sum_uq','Prod_we_iq','Prod_we_psid'}
    set_param([sub5 '/' nm{1}], 'OutDataTypeStr', 'single');
end

%% 3. 改造 M03_Clarke_Park_FB 与 M03_InvPark -> 10 kHz single
subfb = [dst '/M03_Clarke_Park_FB'];
for nm = {'ia','ib','ic','theta_e'}
    set_param([subfb '/' nm{1}], 'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
end
for nm = {'G_2_3','G_m05b','G_m05c','G_invS3'}
    g_orig = get_param([subfb '/' nm{1}], 'Gain');
    set_param([subfb '/' nm{1}], 'Gain', ['single(' g_orig ')'], 'OutDataTypeStr', 'single');
end
for nm = {'Sum_al','Sub_bc','Sum_id','Sum_iq','al_cos','al_sin','be_cos','be_sin'}
    set_param([subfb '/' nm{1}], 'OutDataTypeStr', 'single');
end

subip = [dst '/M03_InvPark'];
for nm = {'ud','uq','theta_e'}
    set_param([subip '/' nm{1}], 'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
end
for nm = {'Sum_ual','Sum_ube','ud_cos','ud_sin','uq_cos','uq_sin'}
    set_param([subip '/' nm{1}], 'OutDataTypeStr', 'single');
end

%% 4. 新建 Circle_Voltage_Limiter 子系统 (圆形内切圆限幅 vs 正方形单轴限幅可切换)
clim = [dst '/Circle_Voltage_Limiter'];
add_block('built-in/SubSystem', clim, 'Position', [520 130 620 220], 'BackgroundColor', '[0.93 0.96 1.0]');
add_block('built-in/Inport', [clim '/ud_in'],  'Position', [30 60 60 74],  'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
add_block('built-in/Inport', [clim '/uq_in'],  'Position', [30 140 60 154], 'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
add_block('built-in/Outport', [clim '/ud_out'], 'Position', [520 60 550 74]);
add_block('built-in/Outport', [clim '/uq_out'], 'Position', [520 140 550 154]);

% 圆形分支: scale = U_max / max(sqrt(ud^2+uq^2), U_max)
add_block('simulink/Math Operations/Product', [clim '/ud2'], 'Position', [120 45 150 75], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/Product', [clim '/uq2'], 'Position', [120 125 150 155], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/Sum', [clim '/sum_sq'], 'Inputs', '++', 'Position', [190 85 215 115], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/Sqrt', [clim '/mag'], 'Position', [245 85 275 115], 'OutDataTypeStr', 'single');
add_block('simulink/Commonly Used Blocks/Constant', [clim '/Umax_c'], 'Value', 'U_max_g4', 'Position', [230 150 280 172], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/MinMax', [clim '/denom'], 'Function', 'max', 'Inputs', '2', 'Position', [310 92 340 128], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/Divide', [clim '/scale'], 'Position', [370 92 400 128], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/Product', [clim '/ud_circ'], 'Position', [430 45 460 75], 'OutDataTypeStr', 'single');
add_block('simulink/Math Operations/Product', [clim '/uq_circ'], 'Position', [430 125 460 155], 'OutDataTypeStr', 'single');

% 方形分支 (用于 use_circle_lim == 0 对比实验)
add_block('simulink/Discontinuities/Saturation', [clim '/ud_sq'], 'UpperLimit', 'U_max_g4', 'LowerLimit', '-U_max_g4', 'Position', [310 210 340 235], 'OutDataTypeStr', 'single');
add_block('simulink/Discontinuities/Saturation', [clim '/uq_sq'], 'UpperLimit', 'U_max_g4', 'LowerLimit', '-U_max_g4', 'Position', [310 260 340 285], 'OutDataTypeStr', 'single');
add_block('simulink/Commonly Used Blocks/Constant', [clim '/Sw_Mode'], 'Value', 'use_circle_lim', 'Position', [340 310 410 330], 'OutDataTypeStr', 'single');
add_block('simulink/Signal Routing/Switch', [clim '/Sw_ud'], 'Criteria', 'u2 > Threshold', 'Threshold', 'single(0.5)', 'Position', [475 50 500 84]);
add_block('simulink/Signal Routing/Switch', [clim '/Sw_uq'], 'Criteria', 'u2 > Threshold', 'Threshold', 'single(0.5)', 'Position', [475 130 500 164]);

add_line(clim, 'ud_in/1', 'ud2/1'); add_line(clim, 'ud_in/1', 'ud2/2');
add_line(clim, 'uq_in/1', 'uq2/1'); add_line(clim, 'uq_in/1', 'uq2/2');
add_line(clim, 'ud2/1', 'sum_sq/1'); add_line(clim, 'uq2/1', 'sum_sq/2');
add_line(clim, 'sum_sq/1', 'mag/1');
add_line(clim, 'mag/1', 'denom/1'); add_line(clim, 'Umax_c/1', 'denom/2');
add_line(clim, 'Umax_c/1', 'scale/1'); add_line(clim, 'denom/1', 'scale/2');
add_line(clim, 'ud_in/1', 'ud_circ/1'); add_line(clim, 'scale/1', 'ud_circ/2');
add_line(clim, 'uq_in/1', 'uq_circ/1'); add_line(clim, 'scale/1', 'uq_circ/2');
add_line(clim, 'ud_in/1', 'ud_sq/1'); add_line(clim, 'uq_in/1', 'uq_sq/1');
add_line(clim, 'ud_circ/1', 'Sw_ud/1'); add_line(clim, 'Sw_Mode/1', 'Sw_ud/2'); add_line(clim, 'ud_sq/1', 'Sw_ud/3');
add_line(clim, 'uq_circ/1', 'Sw_uq/1'); add_line(clim, 'Sw_Mode/1', 'Sw_uq/2'); add_line(clim, 'uq_sq/1', 'Sw_uq/3');
add_line(clim, 'Sw_ud/1', 'ud_out/1'); add_line(clim, 'Sw_uq/1', 'uq_out/1');

%% 5. 顶层连线改造:
%  (a) 在 M05 -> M03_InvPark 之间插入 Circle_Voltage_Limiter
ph5  = get_param([dst '/M05_Current_PI_Decoupled'], 'PortHandles');
phip = get_param([dst '/M03_InvPark'], 'PortHandles');
delete_line(get_param(ph5.Outport(1), 'Line'));
delete_line(get_param(ph5.Outport(2), 'Line'));
phcl = get_param(clim, 'PortHandles');
add_line(dst, ph5.Outport(1), phcl.Inport(1), 'autorouting', 'on');
add_line(dst, ph5.Outport(2), phcl.Inport(2), 'autorouting', 'on');
add_line(dst, phcl.Outport(1), phip.Inport(1), 'autorouting', 'on');
add_line(dst, phcl.Outport(2), phip.Inport(2), 'autorouting', 'on');

% 记录限幅后 (ud', uq') 到第 7 个 Outport
add_block('simulink/Signal Routing/Mux', [dst '/Mux_udq_lim'], 'Inputs', '2', 'Position', [540 245 545 275]);
add_block('built-in/Outport', [dst '/Out_udq_lim'], 'Port', '7', 'Position', [580 253 610 267]);
ph_mux_u = get_param([dst '/Mux_udq_lim'], 'PortHandles');
add_line(dst, phcl.Outport(1), ph_mux_u.Inport(1), 'autorouting', 'on');
add_line(dst, phcl.Outport(2), ph_mux_u.Inport(2), 'autorouting', 'on');
add_line(dst, 'Mux_udq_lim/1', 'Out_udq_lim/1', 'autorouting', 'on');

%  (b) 在 M03_InvPark 的 theta_e 入口插入 1.5*Ts 超前角补偿: theta_e' = theta_e + k_delay_comp*delay_samples*Ts_cur*we
l_th_ip = get_param(phip.Inport(3), 'Line');
src_th_ip = get_param(l_th_ip, 'SrcPortHandle');
delete_line(l_th_ip);

add_block('simulink/Signal Routing/From', [dst '/From_we_comp'], 'GotoTag', 'we', 'Position', [510 300 560 318]);
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_we_comp'], 'OutDataTypeStr', 'single', 'SampleTime', 'Ts_cur', 'Position', [575 300 620 318]);
add_block('simulink/Math Operations/Gain', [dst '/Gain_Lead'], 'Gain', 'k_delay_comp * delay_samples * Ts_cur_f', 'OutDataTypeStr', 'single', 'Position', [635 296 710 322]);
add_block('simulink/Math Operations/Sum', [dst '/Sum_ThLead'], 'Inputs', '++', 'OutDataTypeStr', 'single', 'Position', [730 255 755 295]);
ph_tl = get_param([dst '/Sum_ThLead'], 'PortHandles');
add_line(dst, 'From_we_comp/1', 'DTC_we_comp/1', 'autorouting', 'on');
add_line(dst, 'DTC_we_comp/1', 'Gain_Lead/1', 'autorouting', 'on');
add_line(dst, src_th_ip, ph_tl.Inport(1), 'autorouting', 'on');
ph_gl = get_param([dst '/Gain_Lead'], 'PortHandles');
add_line(dst, ph_gl.Outport(1), ph_tl.Inport(2), 'autorouting', 'on');
add_line(dst, ph_tl.Outport(1), phip.Inport(3), 'autorouting', 'on');

%  (c) 在 M03_InvPark -> M07_SVPWM 之间插入 UnitDelay(1拍) + DTC(double) + ZOH(0.5拍等效)
ph7 = get_param([dst '/M07_SVPWM'], 'PortHandles');
delete_line(get_param(phip.Outport(1), 'Line'));
delete_line(get_param(phip.Outport(2), 'Line'));

for ch = 1:2
    nm = {'al','be'};
    y0 = 130 + (ch-1)*40;
    ud_b  = [dst '/UnitDelay_u' nm{ch}];
    dtc_b = [dst '/DTC_u' nm{ch} '_dbl'];
    zoh_b = [dst '/ZOH_u' nm{ch}];
    add_block('simulink/Discrete/Unit Delay', ud_b, 'SampleTime', 'Ts_cur', 'InitialCondition', 'single(0)', 'Position', [790 y0 820 y0+24]);
    add_block('simulink/Signal Attributes/Data Type Conversion', dtc_b, 'OutDataTypeStr', 'double', 'Position', [840 y0 885 y0+24]);
    add_block('simulink/Discrete/Zero-Order Hold', zoh_b, 'SampleTime', 'Ts_cur', 'Position', [905 y0 935 y0+24]);
    ph_ud  = get_param(ud_b, 'PortHandles');
    ph_dtc = get_param(dtc_b, 'PortHandles');
    ph_zoh = get_param(zoh_b, 'PortHandles');
    add_line(dst, phip.Outport(ch), ph_ud.Inport(1), 'autorouting', 'on');
    add_line(dst, ph_ud.Outport(1), ph_dtc.Inport(1), 'autorouting', 'on');
    add_line(dst, ph_dtc.Outport(1), ph_zoh.Inport(1), 'autorouting', 'on');
    add_line(dst, ph_zoh.Outport(1), ph7.Inport(ch), 'autorouting', 'on');
end

%  (d) 连续 -> 离散 single 采样转换 (双速 Rate Transition 由离散 Inport/DTC 自动衔接)
fb_tags = {'From_ia_fb','From_ib_fb','From_ic_fb','From_th_fb','From_th_ip','From_we','From_n_spd'};
fb_ts   = {'Ts_cur',    'Ts_cur',    'Ts_cur',    'Ts_cur',    'Ts_cur',    'Ts_cur', 'Ts_spd'};
for k = 1:numel(fb_tags)
    fb_blk = [dst '/' fb_tags{k}];
    phf = get_param(fb_blk, 'PortHandles');
    ln = get_param(phf.Outport(1), 'Line');
    dp = get_param(ln, 'DstPortHandle');
    delete_line(ln);
    dtc_name = ['DTC_' fb_tags{k}];
    pos = get_param(fb_blk, 'Position');
    add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/' dtc_name], ...
        'OutDataTypeStr', 'single', 'SampleTime', fb_ts{k}, ...
        'Position', [pos(3)+8, pos(2), pos(3)+46, pos(4)]);
    ph_df = get_param([dst '/' dtc_name], 'PortHandles');
    add_line(dst, phf.Outport(1), ph_df.Inport(1), 'autorouting', 'on');
    for j = 1:numel(dp)
        if dp(j) ~= -1, add_line(dst, ph_df.Outport(1), dp(j), 'autorouting', 'on'); end
    end
end

%  (e) id_ref_zero 转 single (10 kHz); 速度给定保持 double (与 Mon_nact 兼容), 在进 M06 前转 single
set_param([dst '/id_ref_zero'], 'Value', 'single(0)', 'OutDataTypeStr', 'single', 'SampleTime', 'Ts_cur');
ph6 = get_param([dst '/M06_Speed_PI'], 'PortHandles');
l_nr = get_param(ph6.Inport(1), 'Line');
src_nr = get_param(l_nr, 'SrcPortHandle');
delete_line(l_nr);
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_nref_spd'], ...
    'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [100 130 140 150]);
ph_dnr = get_param([dst '/DTC_nref_spd'], 'PortHandles');
add_line(dst, src_nr, ph_dnr.Inport(1), 'autorouting', 'on');
add_line(dst, ph_dnr.Outport(1), ph6.Inport(1), 'autorouting', 'on');

% 配色区分数字控制区 (浅蓝) 与 物理世界区 (保持原样)
set_param([dst '/M06_Speed_PI'],             'BackgroundColor', '[0.90 0.95 1.00]');
set_param([dst '/M05_Current_PI_Decoupled'], 'BackgroundColor', '[0.90 0.95 1.00]');
set_param([dst '/M03_InvPark'],              'BackgroundColor', '[0.90 0.95 1.00]');
set_param([dst '/M03_Clarke_Park_FB'],       'BackgroundColor', '[0.90 0.95 1.00]');

% 保存模型
save_system(dst, dst_file);
fprintf('成功构建并保存: %s\n', dst_file);
fprintf('Fcn 模块数量: %d\n', numel(find_system(dst, 'BlockType', 'Fcn')));
