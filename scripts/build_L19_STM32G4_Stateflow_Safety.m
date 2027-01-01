%% E3: 构建 L19_STM32G4_Stateflow_Safety.slx (Stateflow 监控状态机 + 模拟 TIM Break 硬件封波)
% 基于 L18_STM32G4_HW_Realistic.slx 克隆扩展
% 新增:
%   1) FOC_Safety_Supervisor (Stateflow Chart @ 1 kHz): INIT -> ADC_CALIB -> ROTOR_ALIGN -> RUN -> FAULT_SAFE
%   2) HW_TIM_Break_Gate (连续/快环硬件比较器锁存): max(|ia|,|ib|,|ic|) > I_oc_hw 瞬间封锁 6 路 PWM
%   3) 故障注入源 (母线过压阶跃 Udc_Fault_Step & 硬件过流脉冲 HW_OC_Fault_Step)

cd(fileparts(mfilename('fullpath')));
pmsm_params_e3_safety;

set_param(0, 'ErrorIfLoadNewModel', 'off');
src = 'L18_STM32G4_HW_Realistic';
dst = 'L19_STM32G4_Stateflow_Safety';
dst_file = fullfile(fileparts(pwd), 'models', [dst '.slx']);

if bdIsLoaded(dst), close_system(dst, 0); end
if bdIsLoaded(src), close_system(src, 0); end

load_system(fullfile(fileparts(pwd), 'models', [src '.slx']));
save_system(src, dst_file);
close_system(src, 0);
load_system(dst_file);

% 调整标称起动时刻为 50 ms (在 45 ms 完成 INIT->CALIB->ALIGN 进入 RUN 之后起动!)
set_param([dst '/Step_Start'],   'Time', '0.050');
set_param([dst '/Step_Reverse'], 'Time', '10.0');  % E3 聚焦上电时序与故障注入, 默认关闭反转
set_param([dst '/Load_Torque_TL'], 'Time', '0.110');

%% =========================================================================
%  1. 构建 Stateflow 监控状态机: FOC_Safety_Supervisor (运行于 1 kHz)
%  =========================================================================
sf_blk = [dst '/FOC_Safety_Supervisor'];
add_block('sflib/Chart', sf_blk, 'Position', [280 20 430 110], 'BackgroundColor', '[0.92 0.98 0.92]');

rt = sfroot;
ch = rt.find('-isa', 'Stateflow.Chart', 'Path', sf_blk);
ch.ActionLanguage = 'MATLAB';
ch.ChartUpdate = 'DISCRETE';
ch.SampleTime  = 'Ts_spd';

% 输入数据 (4 路)
d_in = { ...
    {'hw_trip',  'single'}, ...
    {'Udc_meas', 'single'}, ...
    {'n_meas',   'single'}, ...
    {'cmd_run',  'single'} ...
};
for k = 1:numel(d_in)
    d = Stateflow.Data(ch);
    d.Name = d_in{k}{1};
    d.Scope = 'Input';
    d.DataType = d_in{k}{2};
end

% 输出数据 (5 路)
d_out = { ...
    {'state_id',     'single'}, ...
    {'pwm_en',       'single'}, ...
    {'run_en',       'single'}, ...
    {'align_id_ref', 'single'}, ...
    {'fault_code',   'single'} ...
};
for k = 1:numel(d_out)
    d = Stateflow.Data(ch);
    d.Name = d_out{k}{1};
    d.Scope = 'Output';
    d.DataType = d_out{k}{2};
end

% 局部计时器变量 (uint32)
d_cnt = Stateflow.Data(ch);
d_cnt.Name = 'cnt';
d_cnt.Scope = 'Local';
d_cnt.DataType = 'int32';

% 5 个状态节点
s_init = Stateflow.State(ch);
s_init.Name = 'INIT';
s_init.Position = [40 40 160 85];
s_init.LabelString = sprintf('INIT\nentry: state_id=single(0); pwm_en=single(0); run_en=single(0); align_id_ref=single(0); fault_code=single(0); cnt=int32(0);\nduring: cnt=cnt+int32(1);');

s_cal = Stateflow.State(ch);
s_cal.Name = 'ADC_CALIB';
s_cal.Position = [240 40 175 85];
s_cal.LabelString = sprintf('ADC_CALIB\nentry: state_id=single(1); pwm_en=single(0); run_en=single(0); align_id_ref=single(0); cnt=int32(0);\nduring: cnt=cnt+int32(1);');

s_aln = Stateflow.State(ch);
s_aln.Name = 'ROTOR_ALIGN';
s_aln.Position = [455 40 190 85];
s_aln.LabelString = sprintf('ROTOR_ALIGN\nentry: state_id=single(2); pwm_en=single(1); run_en=single(0); align_id_ref=single(3.0); cnt=int32(0);\nduring: cnt=cnt+int32(1);');

s_run = Stateflow.State(ch);
s_run.Name = 'RUN';
s_run.Position = [685 40 165 85];
s_run.LabelString = sprintf('RUN\nentry: state_id=single(3); pwm_en=single(1); run_en=single(1); align_id_ref=single(0);');

s_flt = Stateflow.State(ch);
s_flt.Name = 'FAULT_SAFE';
s_flt.Position = [340 210 240 90];
s_flt.LabelString = sprintf('FAULT_SAFE\nentry: state_id=single(4); pwm_en=single(0); run_en=single(0); align_id_ref=single(0);');

% 默认入口迁移 -> INIT
t0 = Stateflow.Transition(ch);
t0.Destination = s_init;
t0.DestinationOClock = 9;
t0.SourceEndpoint = [10 82];

% 正常上电顺序迁移
t1 = Stateflow.Transition(ch);
t1.Source = s_init; t1.Destination = s_cal;
t1.LabelString = '[cnt >= int32(5) && cmd_run > single(0.5)]';

t2 = Stateflow.Transition(ch);
t2.Source = s_cal; t2.Destination = s_aln;
t2.LabelString = '[cnt >= int32(15)]';

t3 = Stateflow.Transition(ch);
t3.Source = s_aln; t3.Destination = s_run;
t3.LabelString = '[cnt >= int32(25)]';

% 故障触发条件 (分别从 RUN / ROTOR_ALIGN / ADC_CALIB -> FAULT_SAFE, 记录故障码)
fault_srcs = {s_run, s_aln, s_cal};
for k = 1:numel(fault_srcs)
    tf1 = Stateflow.Transition(ch);
    tf1.Source = fault_srcs{k}; tf1.Destination = s_flt;
    tf1.LabelString = '[hw_trip > single(0.5)]{fault_code = single(1);}';

    tf2 = Stateflow.Transition(ch);
    tf2.Source = fault_srcs{k}; tf2.Destination = s_flt;
    tf2.LabelString = '[Udc_meas > single(380.0)]{fault_code = single(2);}';

    tf3 = Stateflow.Transition(ch);
    tf3.Source = fault_srcs{k}; tf3.Destination = s_flt;
    tf3.LabelString = '[Udc_meas < single(200.0)]{fault_code = single(3);}';

    tf4 = Stateflow.Transition(ch);
    tf4.Source = fault_srcs{k}; tf4.Destination = s_flt;
    tf4.LabelString = '[abs(n_meas) > single(2600.0)]{fault_code = single(4);}';
end

%% =========================================================================
%  2. 构建模拟 STM32G4 硬件比较器 + TIM Break 封波门: HW_TIM_Break_Gate
%     连续监测 max(|ia|,|ib|,|ic|) + 故障注入尖峰 > I_oc_hw -> 瞬间锁存封波 (<10 us)!
%  =========================================================================
brk_sub = [dst '/HW_TIM_Break_Gate'];
add_block('built-in/SubSystem', brk_sub, 'Position', [935 120 1020 230], 'BackgroundColor', '[1.00 0.88 0.88]');
add_block('built-in/Inport',  [brk_sub '/Sa_in'],    'Position', [30 30 60 44]);
add_block('built-in/Inport',  [brk_sub '/Sb_in'],    'Position', [30 70 60 84]);
add_block('built-in/Inport',  [brk_sub '/Sc_in'],    'Position', [30 110 60 124]);
add_block('built-in/Inport',  [brk_sub '/pwm_en'],   'Position', [30 155 60 169]);
add_block('built-in/Inport',  [brk_sub '/ia_phys'],  'Position', [30 210 60 224]);
add_block('built-in/Inport',  [brk_sub '/ib_phys'],  'Position', [30 245 60 259]);
add_block('built-in/Inport',  [brk_sub '/ic_phys'],  'Position', [30 280 60 294]);
add_block('built-in/Outport', [brk_sub '/Sa_out'],   'Position', [580 30 610 44]);
add_block('built-in/Outport', [brk_sub '/Sb_out'],   'Position', [580 70 610 84]);
add_block('built-in/Outport', [brk_sub '/Sc_out'],   'Position', [580 110 610 124]);
add_block('built-in/Outport', [brk_sub '/hw_trip'],  'Position', [580 245 610 259]);

% 硬件峰值电流检测 + 故障注入尖峰 (模拟相间短路瞬间冲过 18 A 比较器阈值)
add_block('simulink/Math Operations/Abs', [brk_sub '/Abs_a'], 'Position', [100 205 130 229]);
add_block('simulink/Math Operations/Abs', [brk_sub '/Abs_b'], 'Position', [100 240 130 264]);
add_block('simulink/Math Operations/Abs', [brk_sub '/Abs_c'], 'Position', [100 275 130 299]);
add_block('simulink/Sources/Step', [brk_sub '/OC_Fault_Inj'], 'Time', 'fault_oc_time', 'Before', '0', 'After', 'fault_oc_amp', 'Position', [100 315 130 340]);
add_block('simulink/Math Operations/MinMax', [brk_sub '/Max_I'], 'Function', 'max', 'Inputs', '4', 'Position', [175 215 205 315]);
add_block('simulink/Commonly Used Blocks/Constant', [brk_sub '/Ioc_Th'], 'Value', 'I_oc_hw', 'Position', [170 335 215 355]);
add_block('simulink/Logic and Bit Operations/Relational Operator', [brk_sub '/Comp_OC'], 'Operator', '>', 'Position', [245 250 275 285]);
add_block('simulink/Signal Attributes/Data Type Conversion', [brk_sub '/DTC_oc'], 'OutDataTypeStr', 'double', 'Position', [300 256 335 278]);

% 硬件锁存器 (Memory + Max 实现一旦触发即永久锁存 1, 响应仅 1 个仿真步长 ~5 us!)
add_block('simulink/Math Operations/MinMax', [brk_sub '/Latch_Max'], 'Function', 'max', 'Inputs', '2', 'Position', [365 245 395 285]);
add_block('simulink/Discrete/Memory', [brk_sub '/Mem_Latch'], 'InitialCondition', '0', 'Position', [365 305 395 330]);
% 最终门控使能: gate_en = double(pwm_en) * (1 - hw_trip_latch)
add_block('simulink/Commonly Used Blocks/Constant', [brk_sub '/One_c'], 'Value', '1', 'Position', [365 190 395 210]);
add_block('simulink/Math Operations/Sum', [brk_sub '/Not_Trip'], 'Inputs', '+-', 'Position', [425 195 450 225]);
add_block('simulink/Signal Attributes/Data Type Conversion', [brk_sub '/DTC_en'], 'OutDataTypeStr', 'double', 'Position', [365 152 405 174]);
add_block('simulink/Math Operations/Product', [brk_sub '/Gate_En'], 'Position', [475 155 505 195]);

add_block('simulink/Math Operations/Product', [brk_sub '/Prod_Sa'], 'Position', [525 25 555 55]);
add_block('simulink/Math Operations/Product', [brk_sub '/Prod_Sb'], 'Position', [525 65 555 95]);
add_block('simulink/Math Operations/Product', [brk_sub '/Prod_Sc'], 'Position', [525 105 555 135]);

add_line(brk_sub, 'ia_phys/1', 'Abs_a/1'); add_line(brk_sub, 'ib_phys/1', 'Abs_b/1'); add_line(brk_sub, 'ic_phys/1', 'Abs_c/1');
add_line(brk_sub, 'Abs_a/1', 'Max_I/1'); add_line(brk_sub, 'Abs_b/1', 'Max_I/2'); add_line(brk_sub, 'Abs_c/1', 'Max_I/3'); add_line(brk_sub, 'OC_Fault_Inj/1', 'Max_I/4');
add_line(brk_sub, 'Max_I/1', 'Comp_OC/1'); add_line(brk_sub, 'Ioc_Th/1', 'Comp_OC/2');
add_line(brk_sub, 'Comp_OC/1', 'DTC_oc/1');
add_line(brk_sub, 'DTC_oc/1', 'Latch_Max/1'); add_line(brk_sub, 'Mem_Latch/1', 'Latch_Max/2');
add_line(brk_sub, 'Latch_Max/1', 'Mem_Latch/1');
add_line(brk_sub, 'Latch_Max/1', 'hw_trip/1');
add_line(brk_sub, 'One_c/1', 'Not_Trip/1'); add_line(brk_sub, 'Latch_Max/1', 'Not_Trip/2');
add_line(brk_sub, 'pwm_en/1', 'DTC_en/1');
add_line(brk_sub, 'DTC_en/1', 'Gate_En/1'); add_line(brk_sub, 'Not_Trip/1', 'Gate_En/2');
add_line(brk_sub, 'Sa_in/1', 'Prod_Sa/1'); add_line(brk_sub, 'Gate_En/1', 'Prod_Sa/2'); add_line(brk_sub, 'Prod_Sa/1', 'Sa_out/1');
add_line(brk_sub, 'Sb_in/1', 'Prod_Sb/1'); add_line(brk_sub, 'Gate_En/1', 'Prod_Sb/2'); add_line(brk_sub, 'Prod_Sb/1', 'Sb_out/1');
add_line(brk_sub, 'Sc_in/1', 'Prod_Sc/1'); add_line(brk_sub, 'Gate_En/1', 'Prod_Sc/2'); add_line(brk_sub, 'Prod_Sc/1', 'Sc_out/1');

%% =========================================================================
%  3. 顶层互联: 接入母线过压注入源 + HW_TIM_Break_Gate + Stateflow + 预定位/运行切换
%  =========================================================================
% (a) 在 M07_SVPWM(1..3) -> M08_ThreePhase_Inverter(1..3) 之间插入 HW_TIM_Break_Gate
ph_m7  = get_param([dst '/M07_SVPWM'], 'PortHandles');
ph_m8  = get_param([dst '/M08_ThreePhase_Inverter'], 'PortHandles');
ph_brk = get_param(brk_sub, 'PortHandles');
for k = 1:3
    l_s = get_param(ph_m8.Inport(k), 'Line');
    src_s = get_param(l_s, 'SrcPortHandle');
    delete_line(l_s);
    add_line(dst, src_s, ph_brk.Inport(k), 'autorouting', 'on');
    add_line(dst, ph_brk.Outport(k), ph_m8.Inport(k), 'autorouting', 'on');
end
% 硬件比较器直接采物理相电流 Goto_ia/ib/ic
ph_names = {'a','b','c'};
for k = 1:3
    fn = ['From_i' ph_names{k} '_brk'];
    add_block('simulink/Signal Routing/From', [dst '/' fn], 'GotoTag', ['i' ph_names{k}], 'Position', [870 250+k*20 915 266+k*20]);
    phf = get_param([dst '/' fn], 'PortHandles');
    add_line(dst, phf.Outport(1), ph_brk.Inport(4+k), 'autorouting', 'on');
end

% (b) 母线过压故障注入源 (替换原来的固定 DC_Bus_Udc 常量为 Udc + Step 注入)
add_block('simulink/Sources/Step', [dst '/Udc_OV_Fault'], 'Time', 'fault_ov_time', 'Before', 'Udc', 'After', 'fault_ov_val', 'Position', [620 40 660 66]);
ph_udc = get_param([dst '/Udc_OV_Fault'], 'PortHandles');
% 把 M07_SVPWM(3) 和 M08_ThreePhase_Inverter(4) 的 Udc 端口都接到 Udc_OV_Fault
delete_line(get_param(ph_m7.Inport(3), 'Line'));
delete_line(get_param(ph_m8.Inport(4), 'Line'));
add_line(dst, ph_udc.Outport(1), ph_m7.Inport(3), 'autorouting', 'on');
add_line(dst, ph_udc.Outport(1), ph_m8.Inport(4), 'autorouting', 'on');

% (c) 接入 Stateflow 4 路输入 (hw_trip, Udc_meas, n_meas, cmd_run)
ph_sf = get_param(sf_blk, 'PortHandles');
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_trip_sf'], 'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [215 22 255 40]);
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_udc_sf'],  'OutDataTypeStr', 'single', 'SampleTime', 'Ts_spd', 'Position', [215 46 255 64]);
add_block('simulink/Commonly Used Blocks/Constant', [dst '/Cmd_Run_On'], 'Value', 'single(1)', 'SampleTime', 'Ts_spd', 'OutDataTypeStr', 'single', 'Position', [215 92 255 110]);
ph_dt1 = get_param([dst '/DTC_trip_sf'], 'PortHandles');
ph_dt2 = get_param([dst '/DTC_udc_sf'],  'PortHandles');
ph_enc = get_param([dst '/Encoder_12bit_Speed'], 'PortHandles');
ph_cmd = get_param([dst '/Cmd_Run_On'], 'PortHandles');
add_line(dst, ph_brk.Outport(4), ph_dt1.Inport(1), 'autorouting', 'on');
add_line(dst, ph_dt1.Outport(1), ph_sf.Inport(1),  'autorouting', 'on');
add_line(dst, ph_udc.Outport(1), ph_dt2.Inport(1), 'autorouting', 'on');
add_line(dst, ph_dt2.Outport(1), ph_sf.Inport(2),  'autorouting', 'on');
add_line(dst, ph_enc.Outport(1), ph_sf.Inport(3),  'autorouting', 'on');
add_line(dst, ph_cmd.Outport(1), ph_sf.Inport(4),  'autorouting', 'on');

% Stateflow pwm_en (Outport 2) -> HW_TIM_Break_Gate (Inport 4)
add_line(dst, ph_sf.Outport(2), ph_brk.Inport(4), 'autorouting', 'on');

% (d) 预定位与运行模式指令门控:
%     id_ref -> 来自 Stateflow align_id_ref (ROTOR_ALIGN 时 3.0 A, 其余 0 A, RT 到 10 kHz)
ph_m5 = get_param([dst '/M05_Current_PI_Decoupled'], 'PortHandles');
delete_line(get_param(ph_m5.Inport(1), 'Line'));
add_block('simulink/Signal Attributes/Rate Transition', [dst '/RT_id_align'], 'OutPortSampleTime', 'Ts_cur', 'Position', [450 65 480 88]);
ph_rt_id = get_param([dst '/RT_id_align'], 'PortHandles');
add_line(dst, ph_sf.Outport(4), ph_rt_id.Inport(1), 'autorouting', 'on');
add_line(dst, ph_rt_id.Outport(1), ph_m5.Inport(1), 'autorouting', 'on');

%     iq_ref -> M06 输出 * run_en (仅 RUN 状态允许速度环输出转矩电流, 其余状态强制 0 A)
l_iq = get_param(ph_m5.Inport(2), 'Line');
src_iq = get_param(l_iq, 'SrcPortHandle');
delete_line(l_iq);
add_block('simulink/Math Operations/Product', [dst '/Gate_iq_run'], 'OutDataTypeStr', 'single', 'Position', [365 140 390 175]);
add_block('simulink/Signal Attributes/Rate Transition', [dst '/RT_iq_run'], 'OutPortSampleTime', 'Ts_cur', 'Position', [410 145 440 170]);
ph_giq = get_param([dst '/Gate_iq_run'], 'PortHandles');
ph_riq = get_param([dst '/RT_iq_run'],   'PortHandles');
add_line(dst, src_iq,            ph_giq.Inport(1), 'autorouting', 'on');
add_line(dst, ph_sf.Outport(3),  ph_giq.Inport(2), 'autorouting', 'on');
add_line(dst, ph_giq.Outport(1), ph_riq.Inport(1), 'autorouting', 'on');
add_line(dst, ph_riq.Outport(1), ph_m5.Inport(2),  'autorouting', 'on');

% (e) 新增第 9 个 Outport: Out_Safety_Status = [state_id, pwm_en, fault_code, hw_trip]
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_s1'], 'OutDataTypeStr', 'double', 'Position', [480 20 510 34]);
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_s2'], 'OutDataTypeStr', 'double', 'Position', [480 38 510 52]);
add_block('simulink/Signal Attributes/Data Type Conversion', [dst '/DTC_s3'], 'OutDataTypeStr', 'double', 'Position', [480 56 510 70]);
add_block('simulink/Signal Routing/Mux', [dst '/Mux_Safety'], 'Inputs', '4', 'Position', [530 22 535 90]);
add_block('built-in/Outport', [dst '/Out_Safety_Status'], 'Port', '9', 'Position', [560 49 590 63]);
add_line(dst, ph_sf.Outport(1), get_param([dst '/DTC_s1'], 'PortHandles').Inport(1), 'autorouting', 'on');
add_line(dst, ph_sf.Outport(2), get_param([dst '/DTC_s2'], 'PortHandles').Inport(1), 'autorouting', 'on');
add_line(dst, ph_sf.Outport(5), get_param([dst '/DTC_s3'], 'PortHandles').Inport(1), 'autorouting', 'on');
ph_msf = get_param([dst '/Mux_Safety'], 'PortHandles');
add_line(dst, get_param([dst '/DTC_s1'], 'PortHandles').Outport(1), ph_msf.Inport(1), 'autorouting', 'on');
add_line(dst, get_param([dst '/DTC_s2'], 'PortHandles').Outport(1), ph_msf.Inport(2), 'autorouting', 'on');
add_line(dst, get_param([dst '/DTC_s3'], 'PortHandles').Outport(1), ph_msf.Inport(3), 'autorouting', 'on');
add_line(dst, ph_brk.Outport(4), ph_msf.Inport(4), 'autorouting', 'on');
add_line(dst, 'Mux_Safety/1', 'Out_Safety_Status/1', 'autorouting', 'on');

set_param(dst, 'StopTime', '0.20', 'MaxStep', '5e-6');
save_system(dst, dst_file);
fprintf('成功构建并保存: %s\n', dst_file);
fprintf('Fcn 模块数量: %d | Stateflow 图数量: %d\n', ...
    numel(find_system(dst, 'BlockType', 'Fcn')), ...
    numel(rt.find('-isa', 'Stateflow.Chart', 'Path', sf_blk)));
