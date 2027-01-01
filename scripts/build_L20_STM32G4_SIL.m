%% E4: 构建代码生成目标模型 FOC_Controller_STM32G4.slx + 闭环 MIL/SIL 验证平台 L20_STM32G4_SIL_Verification.slx
% 1) FOC_Controller_STM32G4.slx:
%    纯离散 single (float32), Fixed-step (Ts_cur = 100 us), ert.tlc (Embedded Coder),
%    ARM Cortex-M 目标硬件配置, 含 Stateflow 安全状态机 + 双速率 FOC + 前馈解耦 + 圆形限幅 + 超前角补偿 + 死区补偿
% 2) L20_STM32G4_SIL_Verification.slx:
%    基于 L19 物理对象 (SVPWM + HW TIM Break + 逆变器死区 + PMSM + 12位ADC + 4096 CPR编码器),
%    通过 Model Reference 调用 FOC_Controller_STM32G4, 一键切换 Normal (MIL) <-> SIL!

cd(fileparts(mfilename('fullpath')));
pmsm_params_e3_safety;

% 配置 MinGW64 C 编译器 (用于 Embedded Coder SIL 编译)
if exist('C:\mingw64', 'dir')
    setenv('MW_MINGW64_LOC', 'C:\mingw64');
end

set_param(0, 'ErrorIfLoadNewModel', 'off');
proj_root = fileparts(pwd);
mdl_dir   = fullfile(proj_root, 'models');
ctrl_name = 'FOC_Controller_STM32G4';
ctrl_file = fullfile(mdl_dir, [ctrl_name '.slx']);
top_name  = 'L20_STM32G4_SIL_Verification';
top_file  = fullfile(mdl_dir, [top_name '.slx']);

if bdIsLoaded(top_name),  close_system(top_name, 0);  end
if bdIsLoaded(ctrl_name), close_system(ctrl_name, 0); end
if exist(ctrl_file, 'file'), delete(ctrl_file); end
if exist(top_file,  'file'), delete(top_file);  end

%% =========================================================================
%  Part A: 构建独立代码生成控制器模型 FOC_Controller_STM32G4.slx
%  =========================================================================
new_system(ctrl_name);
open_system(ctrl_name);

% Embedded Coder (ert.tlc) + STM32G4 (ARM Cortex-M) 核心配置
set_param(ctrl_name, ...
    'SolverType', 'Fixed-step', ...
    'Solver', 'FixedStepDiscrete', ...
    'FixedStep', 'Ts_cur', ...
    'SampleTimeConstraint', 'Unconstrained', ...
    'SolverMode', 'SingleTasking', ...
    'SystemTargetFile', 'ert.tlc', ...
    'TargetLang', 'C', ...
    'Toolchain', 'LCC-win64 v2.4.1 | gmake (64-bit Windows)', ...
    'ProdHWDeviceType', 'ARM Compatible->ARM Cortex-M', ...
    'InlineParams', 'on', ...
    'DefaultParameterBehavior', 'Inlined', ...
    'GenerateReport', 'on', ...
    'LaunchReport', 'off', ...
    'GenCodeOnly', 'off', ...
    'PortableWordSizes', 'off', ...
    'CodeExecutionProfiling', 'off', ...
    'CreateSILPILBlock', 'None', ...
    'SupportContinuousTime', 'off', ...
    'SupportNonFinite', 'off', ...
    'PurelyIntegerCode', 'off', ...
    'MatFileLogging', 'off');

% --- 9 路标准 single 嵌入接口输入 (映射到生成 C 代码的 rtU 结构体) ---
in_specs = {
    'n_ref_rpm',   'Ts_spd', [30  40  60  54];
    'n_fb_rpm',    'Ts_spd', [30  90  60 104];
    'Udc_meas',    'Ts_spd', [30 140  60 154];
    'hw_trip',     'Ts_spd', [30 190  60 204];
    'cmd_run',     'Ts_spd', [30 240  60 254];
    'ia_adc',      'Ts_cur', [30 330  60 344];
    'ib_adc',      'Ts_cur', [30 370  60 384];
    'ic_adc',      'Ts_cur', [30 410  60 424];
    'theta_e_rad', 'Ts_cur', [30 460  60 474];
};
for k = 1:size(in_specs,1)
    add_block('built-in/Inport', [ctrl_name '/' in_specs{k,1}], ...
        'Position', in_specs{k,3}, 'OutDataTypeStr', 'single', ...
        'PortDimensions', '1', 'SampleTime', in_specs{k,2});
end

% --- 7 路标准 single 嵌入接口输出 (映射到生成 C 代码的 rtY 结构体) ---
out_specs = {
    'u_alpha_cmd', 'Ts_cur', [1060 310 1090 324];
    'u_beta_cmd',  'Ts_cur', [1060 360 1090 374];
    'pwm_en',      'Ts_spd', [1060  80 1090  94];
    'state_id',    'Ts_spd', [1060  40 1090  54];
    'fault_code',  'Ts_spd', [1060 120 1090 134];
    'id_fb',       'Ts_cur', [1060 430 1090 444];
    'iq_fb',       'Ts_cur', [1060 470 1090 484];
};
for k = 1:size(out_specs,1)
    add_block('built-in/Outport', [ctrl_name '/' out_specs{k,1}], ...
        'Position', out_specs{k,3}, 'OutDataTypeStr', 'single', ...
        'PortDimensions', '1', 'SampleTime', out_specs{k,2});
end

% --- 1. Stateflow 安全监控状态机 (1 kHz) ---
sf_blk = [ctrl_name '/FOC_Safety_Supervisor'];
add_block('sflib/Chart', sf_blk, 'Position', [200 125 360 245], 'BackgroundColor', '[0.92 0.98 0.92]');
rt = sfroot;
ch = rt.find('-isa', 'Stateflow.Chart', 'Path', sf_blk);
ch.ActionLanguage = 'MATLAB';
ch.ChartUpdate = 'DISCRETE';
ch.SampleTime  = 'Ts_spd';

for nm = {'hw_trip','Udc_meas','n_meas','cmd_run'}
    d = Stateflow.Data(ch); d.Name = nm{1}; d.Scope = 'Input'; d.DataType = 'single';
end
for nm = {'state_id','pwm_en','run_en','align_id_ref','fault_code'}
    d = Stateflow.Data(ch); d.Name = nm{1}; d.Scope = 'Output'; d.DataType = 'single';
end
d_cnt = Stateflow.Data(ch); d_cnt.Name = 'cnt'; d_cnt.Scope = 'Local'; d_cnt.DataType = 'int32';

s_init = Stateflow.State(ch); s_init.Name = 'INIT'; s_init.Position = [30 30 160 80];
s_init.LabelString = sprintf('INIT\nentry: state_id=single(0); pwm_en=single(0); run_en=single(0); align_id_ref=single(0); fault_code=single(0); cnt=int32(0);\nduring: cnt=cnt+int32(1);');

s_cal = Stateflow.State(ch); s_cal.Name = 'ADC_CALIB'; s_cal.Position = [220 30 160 80];
s_cal.LabelString = sprintf('ADC_CALIB\nentry: state_id=single(1); pwm_en=single(0); run_en=single(0); align_id_ref=single(0); cnt=int32(0);\nduring: cnt=cnt+int32(1);');

s_aln = Stateflow.State(ch); s_aln.Name = 'ROTOR_ALIGN'; s_aln.Position = [410 30 180 80];
s_aln.LabelString = sprintf('ROTOR_ALIGN\nentry: state_id=single(2); pwm_en=single(1); run_en=single(0); align_id_ref=single(3.0); cnt=int32(0);\nduring: cnt=cnt+int32(1);');

s_run = Stateflow.State(ch); s_run.Name = 'RUN'; s_run.Position = [620 30 160 80];
s_run.LabelString = sprintf('RUN\nentry: state_id=single(3); pwm_en=single(1); run_en=single(1); align_id_ref=single(0);');

s_flt = Stateflow.State(ch); s_flt.Name = 'FAULT_SAFE'; s_flt.Position = [300 180 220 85];
s_flt.LabelString = sprintf('FAULT_SAFE\nentry: state_id=single(4); pwm_en=single(0); run_en=single(0); align_id_ref=single(0);');

t0 = Stateflow.Transition(ch); t0.Destination = s_init; t0.DestinationOClock = 9; t0.SourceEndpoint = [10 70];
t1 = Stateflow.Transition(ch); t1.Source = s_init; t1.Destination = s_cal; t1.LabelString = '[cnt >= int32(5) && cmd_run > single(0.5)]';
t2 = Stateflow.Transition(ch); t2.Source = s_cal;  t2.Destination = s_aln; t2.LabelString = '[cnt >= int32(15)]';
t3 = Stateflow.Transition(ch); t3.Source = s_aln;  t3.Destination = s_run; t3.LabelString = '[cnt >= int32(25)]';
for src_s = {s_run, s_aln, s_cal}
    tf1 = Stateflow.Transition(ch); tf1.Source = src_s{1}; tf1.Destination = s_flt; tf1.LabelString = '[hw_trip > single(0.5)]{fault_code = single(1);}';
    tf2 = Stateflow.Transition(ch); tf2.Source = src_s{1}; tf2.Destination = s_flt; tf2.LabelString = '[Udc_meas > single(380.0)]{fault_code = single(2);}';
    tf3 = Stateflow.Transition(ch); tf3.Source = src_s{1}; tf3.Destination = s_flt; tf3.LabelString = '[Udc_meas < single(200.0)]{fault_code = single(3);}';
    tf4 = Stateflow.Transition(ch); tf4.Source = src_s{1}; tf4.Destination = s_flt; tf4.LabelString = '[abs(n_meas) > single(2600.0)]{fault_code = single(4);}';
end

add_line(ctrl_name, 'hw_trip/1',  'FOC_Safety_Supervisor/1', 'autorouting', 'on');
add_line(ctrl_name, 'Udc_meas/1', 'FOC_Safety_Supervisor/2', 'autorouting', 'on');
add_line(ctrl_name, 'n_fb_rpm/1', 'FOC_Safety_Supervisor/3', 'autorouting', 'on');
add_line(ctrl_name, 'cmd_run/1',  'FOC_Safety_Supervisor/4', 'autorouting', 'on');
add_line(ctrl_name, 'FOC_Safety_Supervisor/1', 'state_id/1',   'autorouting', 'on');
add_line(ctrl_name, 'FOC_Safety_Supervisor/2', 'pwm_en/1',     'autorouting', 'on');
add_line(ctrl_name, 'FOC_Safety_Supervisor/5', 'fault_code/1', 'autorouting', 'on');

% --- 2. M06 转速外环 PI (1 kHz single, Forward Euler + 抗饱和) ---
s_m6 = [ctrl_name '/M06_Speed_PI_Discrete'];
add_block('built-in/SubSystem', s_m6, 'Position', [200 25 360 100], 'BackgroundColor', '[0.93 0.96 1.00]');
add_block('built-in/Inport',  [s_m6 '/n_ref'], 'Position', [20 30 50 44]);
add_block('built-in/Inport',  [s_m6 '/n_fb'],  'Position', [20 75 50 89]);
add_block('built-in/Outport', [s_m6 '/iq_ref'], 'Position', [520 50 550 64]);
add_block('simulink/Math Operations/Sum',  [s_m6 '/Sum_e'], 'Inputs', '+-', 'Position', [85 40 105 70]);
add_block('simulink/Math Operations/Gain', [s_m6 '/G_rad'], 'Gain', 'single(pi/30)', 'Position', [130 40 175 70]);
add_block('simulink/Math Operations/Gain', [s_m6 '/G_Kp'],  'Gain', 'Kp_spd_g4', 'Position', [215 15 260 45]);
add_block('simulink/Math Operations/Gain', [s_m6 '/G_Ki'],  'Gain', 'Ki_spd_g4', 'Position', [215 65 260 95]);
add_block('simulink/Math Operations/Sum',  [s_m6 '/Sum_aw'], 'Inputs', '++', 'Position', [290 65 310 100]);
add_block('simulink/Discrete/Discrete-Time Integrator', [s_m6 '/Int_spd'], ...
    'IntegratorMethod', 'Accumulation: Forward Euler', 'gainval', '1.0', 'SampleTime', 'Ts_spd', ...
    'OutDataTypeStr', 'single', 'Position', [335 65 370 100]);
add_block('simulink/Math Operations/Sum',  [s_m6 '/Sum_pi'], 'Inputs', '++', 'Position', [400 35 420 75]);
add_block('simulink/Discontinuities/Saturation', [s_m6 '/Sat_I'], 'UpperLimit', 'single(I_max)', 'LowerLimit', 'single(-I_max)', 'Position', [450 40 480 70]);
add_block('simulink/Math Operations/Sum',  [s_m6 '/Sum_sat'], 'Inputs', '+-', 'Position', [450 115 470 145]);
add_block('simulink/Math Operations/Gain', [s_m6 '/G_Kb'], 'Gain', 'Kb_spd_g4', 'Position', [365 115 415 145]);
add_line(s_m6, 'n_ref/1', 'Sum_e/1'); add_line(s_m6, 'n_fb/1', 'Sum_e/2');
add_line(s_m6, 'Sum_e/1', 'G_rad/1');
add_line(s_m6, 'G_rad/1', 'G_Kp/1'); add_line(s_m6, 'G_rad/1', 'G_Ki/1');
add_line(s_m6, 'G_Ki/1', 'Sum_aw/1'); add_line(s_m6, 'G_Kb/1', 'Sum_aw/2');
add_line(s_m6, 'Sum_aw/1', 'Int_spd/1');
add_line(s_m6, 'G_Kp/1', 'Sum_pi/1'); add_line(s_m6, 'Int_spd/1', 'Sum_pi/2');
add_line(s_m6, 'Sum_pi/1', 'Sat_I/1'); add_line(s_m6, 'Sat_I/1', 'iq_ref/1');
add_line(s_m6, 'Sat_I/1', 'Sum_sat/1'); add_line(s_m6, 'Sum_pi/1', 'Sum_sat/2');
add_line(s_m6, 'Sum_sat/1', 'G_Kb/1');

add_line(ctrl_name, 'n_ref_rpm/1', 'M06_Speed_PI_Discrete/1', 'autorouting', 'on');
add_line(ctrl_name, 'n_fb_rpm/1',  'M06_Speed_PI_Discrete/2', 'autorouting', 'on');

% 门控 iq_ref = M06 * run_en, 并做 1 kHz -> 10 kHz Rate Transition
add_block('simulink/Math Operations/Product', [ctrl_name '/Gate_iq'], 'OutDataTypeStr', 'single', 'Position', [420 55 450 90]);
add_block('simulink/Signal Attributes/Rate Transition', [ctrl_name '/RT_iq'], 'OutPortSampleTime', 'Ts_cur', 'Position', [480 60 510 85]);
add_block('simulink/Signal Attributes/Rate Transition', [ctrl_name '/RT_id'], 'OutPortSampleTime', 'Ts_cur', 'Position', [480 185 510 210]);
add_block('simulink/Math Operations/Gain', [ctrl_name '/G_we'], 'Gain', 'single(pn*pi/30)', 'Position', [210 270 265 295]);
add_block('simulink/Signal Attributes/Rate Transition', [ctrl_name '/RT_we'], 'OutPortSampleTime', 'Ts_cur', 'Position', [480 270 510 295]);

add_line(ctrl_name, 'M06_Speed_PI_Discrete/1', 'Gate_iq/1', 'autorouting', 'on');
add_line(ctrl_name, 'FOC_Safety_Supervisor/3', 'Gate_iq/2', 'autorouting', 'on');
add_line(ctrl_name, 'Gate_iq/1', 'RT_iq/1', 'autorouting', 'on');
add_line(ctrl_name, 'FOC_Safety_Supervisor/4', 'RT_id/1', 'autorouting', 'on');
add_line(ctrl_name, 'n_fb_rpm/1', 'G_we/1', 'autorouting', 'on');
add_line(ctrl_name, 'G_we/1', 'RT_we/1', 'autorouting', 'on');

% --- 3. 10 kHz 核心 FOC 算法子系统 (Clarke/Park + 电流环解耦PI + 圆形限幅 + 超前角反Park + 死区补偿) ---
% 使用 MATLAB Function 模块 (100% 支持 Embedded Coder single C 代码生成, 结构最清晰且零代数环!)
% 注: 内部完全遵循前向欧拉单精度浮点方程, 生成的代码直接对应 STM32G4 TIM1 10 kHz 中断 ISR!
s_isr = [ctrl_name '/FOC_10kHz_FastISR'];
add_block('simulink/User-Defined Functions/MATLAB Function', s_isr, 'Position', [580 280 790 480], 'BackgroundColor', '[1.00 0.96 0.88]');
em = rt.find('-isa', 'Stateflow.EMChart', 'Path', s_isr);
em.Script = sprintf([ ...
    'function [u_alpha_cmd, u_beta_cmd, id_fb, iq_fb] = FOC_10kHz_FastISR( ...\n' ...
    '    id_ref, iq_ref, ia, ib, ic, theta_e, we)\n' ...
    '%% STM32G4 10 kHz 电流环高速中断 (纯 single 浮点, 前向欧拉, 零 Fcn)\n' ...
    '%% 持久状态量 (对应 C 静态变量 static float32_T)\n' ...
    'persistent int_d int_q ua_z1 ub_z1;\n' ...
    'if isempty(int_d)\n' ...
    '    int_d = single(0.0); int_q = single(0.0);\n' ...
    '    ua_z1 = single(0.0); ub_z1 = single(0.0);\n' ...
    'end\n\n' ...
    '%% 标定参数常量 (single 内联)\n' ...
    'Kp_i   = single(8.5);\n' ...
    'Ki_id  = single(0.2875);   %% Rs * wcc * Ts_cur\n' ...
    'Ld     = single(0.0085);\n' ...
    'psi_f  = single(0.175);\n' ...
    'Ts     = single(1.0e-4);\n' ...
    'Umax   = single(179.5559); %% Udc / sqrt(3)\n' ...
    'Vdead  = single(9.33);     %% 3 us / 100 us * 311 V\n' ...
    'Iband  = single(0.05);\n\n' ...
    '%% 1) Clarke + Park 变换 (等幅值 2/3)\n' ...
    'i_alpha = single(0.6666667) * (ia - single(0.5)*ib - single(0.5)*ic);\n' ...
    'i_beta  = single(0.5773503) * (ib - ic);\n' ...
    'ct = cos(theta_e); st = sin(theta_e);\n' ...
    'id_fb =  ct * i_alpha + st * i_beta;\n' ...
    'iq_fb = -st * i_alpha + ct * i_beta;\n\n' ...
    '%% 2) d/q 电流环前向欧拉 PI + 前馈解耦\n' ...
    'ed = id_ref - id_fb;\n' ...
    'eq = iq_ref - iq_fb;\n' ...
    'ud_raw = Kp_i * ed + int_d - we * Ld * iq_fb;\n' ...
    'uq_raw = Kp_i * eq + int_q + we * (Ld * id_fb + psi_f);\n\n' ...
    '%% 3) 圆形电压矢量限幅 (防 SVPWM 过调制)\n' ...
    'umag = sqrt(ud_raw*ud_raw + uq_raw*uq_raw);\n' ...
    'if umag > Umax\n' ...
    '    sc = Umax / umag;\n' ...
    '    ud_lim = ud_raw * sc;\n' ...
    '    uq_lim = uq_raw * sc;\n' ...
    'else\n' ...
    '    ud_lim = ud_raw;\n' ...
    '    uq_lim = uq_raw;\n' ...
    'end\n\n' ...
    '%% 积分器前向更新 (限幅钳位防止积分饱和)\n' ...
    'int_d = int_d + Ki_id * ed;\n' ...
    'int_q = int_q + Ki_id * eq;\n' ...
    'if int_d > Umax, int_d = Umax; elseif int_d < -Umax, int_d = -Umax; end\n' ...
    'if int_q > Umax, int_q = Umax; elseif int_q < -Umax, int_q = -Umax; end\n\n' ...
    '%% 4) 1.5*Ts 数字控制延迟超前角补偿 + 反 Park + z^-1 一拍计算延迟\n' ...
    'th_comp = theta_e + single(1.5) * Ts * we;\n' ...
    'cc = cos(th_comp); sc_a = sin(th_comp);\n' ...
    'ua_now = cc * ud_lim - sc_a * uq_lim;\n' ...
    'ub_now = sc_a * ud_lim + cc * uq_lim;\n' ...
    'ua_del = ua_z1; ub_del = ub_z1;\n' ...
    'ua_z1  = ua_now; ub_z1 = ub_now;\n\n' ...
    '%% 5) 软件极性斜坡死区补偿 (2/3 Clarke 合成)\n' ...
    'sa = ia / Iband; if sa > single(1), sa = single(1); elseif sa < single(-1), sa = single(-1); end\n' ...
    'sb = ib / Iband; if sb > single(1), sb = single(1); elseif sb < single(-1), sb = single(-1); end\n' ...
    'sc_i = ic / Iband; if sc_i > single(1), sc_i = single(1); elseif sc_i < single(-1), sc_i = single(-1); end\n' ...
    'dua = Vdead * sa; dub = Vdead * sb; duc = Vdead * sc_i;\n' ...
    'u_alpha_cmd = ua_del + single(0.6666667) * (dua - single(0.5)*dub - single(0.5)*duc);\n' ...
    'u_beta_cmd  = ub_del + single(0.5773503) * (dub - duc);\n' ...
    'end\n']);

add_line(ctrl_name, 'RT_id/1',       'FOC_10kHz_FastISR/1', 'autorouting', 'on');
add_line(ctrl_name, 'RT_iq/1',       'FOC_10kHz_FastISR/2', 'autorouting', 'on');
add_line(ctrl_name, 'ia_adc/1',      'FOC_10kHz_FastISR/3', 'autorouting', 'on');
add_line(ctrl_name, 'ib_adc/1',      'FOC_10kHz_FastISR/4', 'autorouting', 'on');
add_line(ctrl_name, 'ic_adc/1',      'FOC_10kHz_FastISR/5', 'autorouting', 'on');
add_line(ctrl_name, 'theta_e_rad/1', 'FOC_10kHz_FastISR/6', 'autorouting', 'on');
add_line(ctrl_name, 'RT_we/1',       'FOC_10kHz_FastISR/7', 'autorouting', 'on');

add_line(ctrl_name, 'FOC_10kHz_FastISR/1', 'u_alpha_cmd/1', 'autorouting', 'on');
add_line(ctrl_name, 'FOC_10kHz_FastISR/2', 'u_beta_cmd/1',  'autorouting', 'on');
add_line(ctrl_name, 'FOC_10kHz_FastISR/3', 'id_fb/1',       'autorouting', 'on');
add_line(ctrl_name, 'FOC_10kHz_FastISR/4', 'iq_fb/1',       'autorouting', 'on');

save_system(ctrl_name, ctrl_file);
fprintf('成功构建代码生成控制器模型: %s\n', ctrl_file);

%% =========================================================================
%  Part B: 构建闭环 MIL / SIL 对比验证顶层模型 L20_STM32G4_SIL_Verification.slx
%  从 L19 克隆物理对象与外设, 将全部数字控制替换为 Model Reference (Controller_REF)
%  =========================================================================
src_l19 = 'L19_STM32G4_Stateflow_Safety';
if bdIsLoaded(src_l19), close_system(src_l19, 0); end
load_system(fullfile(mdl_dir, [src_l19 '.slx']));
save_system(src_l19, top_file);
close_system(src_l19, 0);
load_system(top_file);

% 删去 L19 顶层中的旧数字控制散块, 保留全部物理对象 + ADC + 编码器 + SVPWM + HW Break + 逆变器死区 + 故障源
del_blks = { ...
    'FOC_Safety_Supervisor', 'M06_Speed_PI', 'M05_Current_PI_Decoupled', ...
    'Circle_Voltage_Limiter', 'M03_Clarke_Park_FB', 'M03_InvPark', 'Deadtime_Compensator', ...
    'Gain_Lead', 'Sum_ThLead', 'UnitDelay_ual', 'UnitDelay_ube', ...
    'Gate_iq_run', 'RT_iq_run', 'RT_id_align', 'id_ref_zero', ...
    'DTC_From_we', 'DTC_From_th_fb', 'DTC_From_th_ip', 'DTC_we_comp', ...
    'From_id', 'From_iq', 'From_we', 'From_we_comp', 'From_th_fb', 'From_th_ip', ...
    'Goto_id_fb', 'Goto_iq_fb', 'Mon_id', 'Mon_iq', 'Mux_udq_lim', 'Out_udq_lim', ...
    'DTC_nref_spd', 'DTC_trip_sf', 'DTC_udc_sf', 'Cmd_Run_On', ...
    'DTC_s1', 'DTC_s2', 'DTC_s3', 'Mux_Safety', 'Out_Safety_Status', ...
    'Out_idq', 'Scope_Level5_FOC', 'DC_Bus_Udc'};
for k = 1:numel(del_blks)
    bp = [top_name '/' del_blks{k}];
    if ~isempty(find_system(top_name, 'SearchDepth', 1, 'Name', del_blks{k}))
        % 先删连线再删块
        ph = get_param(bp, 'PortHandles');
        for p = [ph.Inport ph.Outport]
            lh = get_param(p, 'Line');
            if lh ~= -1, delete_line(lh); end
        end
        delete_block(bp);
    end
end
% 清理悬空线
all_lines = find_system(top_name, 'FindAll', 'on', 'SearchDepth', 1, 'Type', 'line');
for lh = all_lines'
    if any(get_param(lh, 'SrcPortHandle') == -1) || any(get_param(lh, 'DstPortHandle') == -1)
        delete_line(lh);
    end
end

% 插入 Model Reference 块: Controller_REF -> FOC_Controller_STM32G4
ref_blk = [top_name '/Controller_REF'];
add_block('simulink/Ports & Subsystems/Model', ref_blk, ...
    'ModelName', ctrl_name, ...
    'SimulationMode', 'Normal', ...
    'Position', [360 110 580 390], ...
    'BackgroundColor', '[0.88 0.96 1.00]');

% 接入 9 路 single 输入到 Controller_REF
add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_nref'], 'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [250 115 290 133]);
add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_udc'],  'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [250 175 290 193]);
add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_trip'], 'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [250 205 290 223]);
add_block('simulink/Commonly Used Blocks/Constant', [top_name '/Cmd_Run'], 'Value', 'single(1)', 'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [250 235 290 253]);
add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_th'],   'OutDataTypeStr', 'single', 'SampleTime', 'Ts_cur', 'Position', [250 355 290 373]);

ph_ref = get_param(ref_blk, 'PortHandles');
ph_sum = get_param([top_name '/Sum_SpeedRef'], 'PortHandles');
ph_enc = get_param([top_name '/Encoder_12bit_Speed'], 'PortHandles');
ph_udc = get_param([top_name '/Udc_OV_Fault'], 'PortHandles');
ph_brk = get_param([top_name '/HW_TIM_Break_Gate'], 'PortHandles');
ph_adc = get_param([top_name '/ADC_12bit_Chain'], 'PortHandles');
ph_z1  = get_param([top_name '/DTC_ual_dbl'], 'PortHandles');
ph_z2  = get_param([top_name '/DTC_ube_dbl'], 'PortHandles');

add_line(top_name, ph_sum.Outport(1), get_param([top_name '/DTC_nref'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/DTC_nref'],'PortHandles').Outport(1), ph_ref.Inport(1), 'autorouting', 'on');
add_line(top_name, ph_enc.Outport(1), ph_ref.Inport(2), 'autorouting', 'on');
add_line(top_name, ph_udc.Outport(1), get_param([top_name '/DTC_udc'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/DTC_udc'],'PortHandles').Outport(1), ph_ref.Inport(3), 'autorouting', 'on');
add_line(top_name, ph_brk.Outport(4), get_param([top_name '/DTC_trip'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/DTC_trip'],'PortHandles').Outport(1), ph_ref.Inport(4), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/Cmd_Run'],'PortHandles').Outport(1), ph_ref.Inport(5), 'autorouting', 'on');
add_line(top_name, ph_adc.Outport(1), ph_ref.Inport(6), 'autorouting', 'on');
add_line(top_name, ph_adc.Outport(2), ph_ref.Inport(7), 'autorouting', 'on');
add_line(top_name, ph_adc.Outport(3), ph_ref.Inport(8), 'autorouting', 'on');
add_block('simulink/Signal Routing/From', [top_name '/From_th_ctrl'], 'GotoTag', 'theta_e', 'Position', [185 355 235 373]);
add_line(top_name, get_param([top_name '/From_th_ctrl'],'PortHandles').Outport(1), get_param([top_name '/DTC_th'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/DTC_th'],'PortHandles').Outport(1), ph_ref.Inport(9), 'autorouting', 'on');

% 接入 Controller_REF 输出 -> ZOH -> SVPWM & HW_TIM_Break_Gate
add_line(top_name, ph_ref.Outport(1), ph_z1.Inport(1), 'autorouting', 'on');
add_line(top_name, ph_ref.Outport(2), ph_z2.Inport(1), 'autorouting', 'on');
add_line(top_name, ph_ref.Outport(3), ph_brk.Inport(4), 'autorouting', 'on');

% 清理并重建清晰的顶层验收输出端口 (Out_idq, Out_ualbe, Out_Safety_Status)
add_block('simulink/Signal Routing/Mux', [top_name '/Mux_idq_out'], 'Inputs', '2', 'Position', [650 355 655 395]);
add_block('built-in/Outport', [top_name '/Out_idq'], 'Position', [690 368 720 382]);
add_line(top_name, ph_ref.Outport(6), get_param([top_name '/Mux_idq_out'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, ph_ref.Outport(7), get_param([top_name '/Mux_idq_out'],'PortHandles').Inport(2), 'autorouting', 'on');
add_line(top_name, 'Mux_idq_out/1', 'Out_idq/1', 'autorouting', 'on');

add_block('simulink/Signal Routing/Mux', [top_name '/Mux_ualbe_out'], 'Inputs', '2', 'Position', [650 110 655 150]);
add_block('built-in/Outport', [top_name '/Out_ualbe'], 'Position', [690 123 720 137]);
add_line(top_name, ph_ref.Outport(1), get_param([top_name '/Mux_ualbe_out'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, ph_ref.Outport(2), get_param([top_name '/Mux_ualbe_out'],'PortHandles').Inport(2), 'autorouting', 'on');
add_line(top_name, 'Mux_ualbe_out/1', 'Out_ualbe/1', 'autorouting', 'on');

add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_o1'], 'OutDataTypeStr', 'double', 'Position', [630 205 660 219]);
add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_o2'], 'OutDataTypeStr', 'double', 'Position', [630 225 660 239]);
add_block('simulink/Signal Attributes/Data Type Conversion', [top_name '/DTC_o3'], 'OutDataTypeStr', 'double', 'Position', [630 245 660 259]);
add_block('simulink/Signal Routing/Mux', [top_name '/Mux_saf_out'], 'Inputs', '4', 'Position', [690 205 695 280]);
add_block('built-in/Outport', [top_name '/Out_Safety_Status'], 'Position', [730 235 760 249]);
add_line(top_name, ph_ref.Outport(4), get_param([top_name '/DTC_o1'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, ph_ref.Outport(3), get_param([top_name '/DTC_o2'],'PortHandles').Inport(1), 'autorouting', 'on');
add_line(top_name, ph_ref.Outport(5), get_param([top_name '/DTC_o3'],'PortHandles').Inport(1), 'autorouting', 'on');
ph_ms = get_param([top_name '/Mux_saf_out'], 'PortHandles');
add_line(top_name, get_param([top_name '/DTC_o1'],'PortHandles').Outport(1), ph_ms.Inport(1), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/DTC_o2'],'PortHandles').Outport(1), ph_ms.Inport(2), 'autorouting', 'on');
add_line(top_name, get_param([top_name '/DTC_o3'],'PortHandles').Outport(1), ph_ms.Inport(3), 'autorouting', 'on');
add_line(top_name, ph_brk.Outport(4), ph_ms.Inport(4), 'autorouting', 'on');
add_line(top_name, 'Mux_saf_out/1', 'Out_Safety_Status/1', 'autorouting', 'on');

set_param(top_name, 'StopTime', '0.20', 'MaxStep', '5e-6');
save_system(top_name, top_file);
fprintf('成功构建闭环 MIL/SIL 验证模型: %s\n', top_file);
