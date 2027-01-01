%% E2: 构建 L18_STM32G4_HW_Realistic.slx (12 位 ADC + 3 us 死区与补偿 + 12 位编码器测速)
% 基于 L17_STM32G4_Discrete_FOC.slx 克隆扩展, 100% 纯基础模块 (0 个 Fcn 模块)

cd(fileparts(mfilename('fullpath')));
pmsm_params_e2_hw;

set_param(0, 'ErrorIfLoadNewModel', 'off');
src = 'L17_STM32G4_Discrete_FOC';
dst = 'L18_STM32G4_HW_Realistic';
dst_file = fullfile(fileparts(pwd), 'models', [dst '.slx']);

if bdIsLoaded(dst), close_system(dst, 0); end
if bdIsLoaded(src), close_system(src, 0); end

load_system(fullfile(fileparts(pwd), 'models', [src '.slx']));
save_system(src, dst_file);
close_system(src, 0);
load_system(dst_file);

%% =========================================================================
%  模块 1: ADC_12bit_Chain (每相串联在 DTC_From_i{a,b,c}_fb 之前, 10 kHz 采样)
%  =========================================================================
adc_sub = [dst '/ADC_12bit_Chain'];
add_block('built-in/SubSystem', adc_sub, 'Position', [520 420 640 520], 'BackgroundColor', '[1.00 0.95 0.90]');
ph_names = {'a','b','c'};
off_vars = {'adc_off_a','adc_off_b','adc_off_c'};
seeds    = {'101','202','303'};

add_block('simulink/Commonly Used Blocks/Constant', [adc_sub '/En_ADC'], 'Value', 'en_adc', 'SampleTime', 'Ts_cur', 'Position', [30 20 80 40]);
add_block('simulink/Commonly Used Blocks/Constant', [adc_sub '/En_Cal'], 'Value', 'en_adc_cal', 'SampleTime', 'Ts_cur', 'Position', [30 55 80 75]);

for k = 1:3
    y = 110 + (k-1)*120;
    ch = ph_names{k};
    add_block('built-in/Inport',  [adc_sub '/i' ch '_in'],  'Position', [30 y 60 y+14]);
    add_block('built-in/Outport', [adc_sub '/i' ch '_out'], 'Position', [560 y 590 y+14]);
    % 10 kHz ZOH 同步采样
    add_block('simulink/Discrete/Zero-Order Hold', [adc_sub '/ZOH_' ch], 'SampleTime', 'Ts_cur', 'Position', [90 y-6 120 y+20]);
    % 运放零漂偏置 + 采样白噪声
    add_block('simulink/Commonly Used Blocks/Constant', [adc_sub '/Off_' ch], 'Value', off_vars{k}, 'SampleTime', 'Ts_cur', 'Position', [90 y+36 145 y+56]);
    add_block('simulink/Sources/Uniform Random Number', [adc_sub '/Noise_' ch], ...
        'Minimum', '-adc_noise_amp', 'Maximum', 'adc_noise_amp', 'Seed', seeds{k}, 'SampleTime', 'Ts_cur', ...
        'Position', [90 y+66 130 y+90]);
    add_block('simulink/Math Operations/Sum', [adc_sub '/Sum_Raw_' ch], 'Inputs', '+++', 'Position', [180 y-6 205 y+36]);
    % 限幅 ±20 A + 12 位量化 (9.77 mA/LSB)
    add_block('simulink/Discontinuities/Saturation', [adc_sub '/Sat_' ch], 'UpperLimit', 'adc_full_scale', 'LowerLimit', '-adc_full_scale', 'Position', [235 y-4 265 y+22]);
    add_block('simulink/Discontinuities/Quantizer', [adc_sub '/Quant_' ch], 'QuantizationInterval', 'adc_lsb_A', 'Position', [295 y-4 325 y+22]);
    % 软件零漂校准: 扣除 en_adc_cal * offset
    add_block('simulink/Math Operations/Product', [adc_sub '/Prod_Cal_' ch], 'Position', [295 y+42 325 y+68]);
    add_block('simulink/Math Operations/Sum', [adc_sub '/Sum_Cal_' ch], 'Inputs', '+-', 'Position', [365 y-4 390 y+26]);
    % 开关 en_adc: 1->ADC输出, 0->理想采样
    add_block('simulink/Signal Routing/Switch', [adc_sub '/Sw_' ch], 'Criteria', 'u2 > Threshold', 'Threshold', '0.5', 'Position', [440 y-8 470 y+28]);
    % 转 single
    add_block('simulink/Signal Attributes/Data Type Conversion', [adc_sub '/DTC_' ch], 'OutDataTypeStr', 'single', 'Position', [500 y-4 535 y+22]);

    add_line(adc_sub, ['i' ch '_in/1'], ['ZOH_' ch '/1']);
    add_line(adc_sub, ['ZOH_' ch '/1'], ['Sum_Raw_' ch '/1']);
    add_line(adc_sub, ['Off_' ch '/1'], ['Sum_Raw_' ch '/2']);
    add_line(adc_sub, ['Noise_' ch '/1'], ['Sum_Raw_' ch '/3']);
    add_line(adc_sub, ['Sum_Raw_' ch '/1'], ['Sat_' ch '/1']);
    add_line(adc_sub, ['Sat_' ch '/1'], ['Quant_' ch '/1']);
    add_line(adc_sub, ['Off_' ch '/1'], ['Prod_Cal_' ch '/1']);
    add_line(adc_sub, 'En_Cal/1', ['Prod_Cal_' ch '/2']);
    add_line(adc_sub, ['Quant_' ch '/1'], ['Sum_Cal_' ch '/1']);
    add_line(adc_sub, ['Prod_Cal_' ch '/1'], ['Sum_Cal_' ch '/2']);
    add_line(adc_sub, ['Sum_Cal_' ch '/1'], ['Sw_' ch '/1']);
    add_line(adc_sub, 'En_ADC/1', ['Sw_' ch '/2']);
    add_line(adc_sub, ['ZOH_' ch '/1'], ['Sw_' ch '/3']);
    add_line(adc_sub, ['Sw_' ch '/1'], ['DTC_' ch '/1']);
    add_line(adc_sub, ['DTC_' ch '/1'], ['i' ch '_out/1']);
end

% 接入顶层: 替换 DTC_From_ia_fb / ib / ic -> ADC_12bit_Chain
ph_adc = get_param(adc_sub, 'PortHandles');
for k = 1:3
    ch = ph_names{k};
    fb_b  = [dst '/From_i' ch '_fb'];
    dtc_b = [dst '/DTC_From_i' ch '_fb'];
    ph_fb  = get_param(fb_b, 'PortHandles');
    ph_dtc = get_param(dtc_b, 'PortHandles');
    % 断开旧线
    delete_line(get_param(ph_fb.Outport(1), 'Line'));
    l_out = get_param(ph_dtc.Outport(1), 'Line');
    dst_p = get_param(l_out, 'DstPortHandle');
    delete_line(l_out);
    delete_block(dtc_b);
    % 连入 ADC_12bit_Chain
    add_line(dst, ph_fb.Outport(1), ph_adc.Inport(k), 'autorouting', 'on');
    for j = 1:numel(dst_p)
        if dst_p(j) ~= -1, add_line(dst, ph_adc.Outport(k), dst_p(j), 'autorouting', 'on'); end
    end
end

%% =========================================================================
%  模块 2a: Deadtime_Plant_Distortion (插在 M08 逆变器 -> PMSM 本体之间, 连续域)
%  =========================================================================
dtp_sub = [dst '/Deadtime_Plant_Distortion'];
add_block('built-in/SubSystem', dtp_sub, 'Position', [1030 120 1135 230], 'BackgroundColor', '[1.00 0.92 0.92]');
add_block('simulink/Math Operations/Sum', [dtp_sub '/Sum_CM'], 'Inputs', '+++', 'Position', [290 250 315 290]);
add_block('simulink/Math Operations/Gain', [dtp_sub '/Gain_1_3'], 'Gain', '1/3', 'Position', [340 258 380 282]);

for k = 1:3
    y = 40 + (k-1)*80;
    ch = ph_names{k};
    add_block('built-in/Inport',  [dtp_sub '/u' ch '_in'],  'Position', [30 y 60 y+14]);
    add_block('built-in/Inport',  [dtp_sub '/i' ch '_in'],  'Position', [30 y+32 60 y+46]);
    add_block('built-in/Outport', [dtp_sub '/u' ch '_out'], 'Position', [520 y 550 y+14]);
    % 平滑极性压降: du_x = en_deadtime * V_dead * sat(i_x / I_dt_phys_band, -1, 1)
    add_block('simulink/Math Operations/Gain', [dtp_sub '/G_invI_' ch], 'Gain', '1/I_dt_phys_band', 'Position', [100 y+26 145 y+52]);
    add_block('simulink/Discontinuities/Saturation', [dtp_sub '/Sat_s_' ch], 'UpperLimit', '1', 'LowerLimit', '-1', 'Position', [170 y+26 200 y+52]);
    add_block('simulink/Math Operations/Gain', [dtp_sub '/G_Vd_' ch], 'Gain', 'en_deadtime * V_dead', 'Position', [225 y+26 270 y+52]);
    % 减去共模均值 (星形浮地中点保持 ua+ub+uc = 0)
    add_block('simulink/Math Operations/Sum', [dtp_sub '/Sub_CM_' ch], 'Inputs', '+-', 'Position', [405 y+24 430 y+54]);
    add_block('simulink/Math Operations/Sum', [dtp_sub '/Sub_u_' ch],  'Inputs', '+-', 'Position', [460 y-2 485 y+28]);

    add_line(dtp_sub, ['i' ch '_in/1'], ['G_invI_' ch '/1']);
    add_line(dtp_sub, ['G_invI_' ch '/1'], ['Sat_s_' ch '/1']);
    add_line(dtp_sub, ['Sat_s_' ch '/1'], ['G_Vd_' ch '/1']);
    add_line(dtp_sub, ['G_Vd_' ch '/1'], ['Sum_CM/' num2str(k)]);
    add_line(dtp_sub, ['G_Vd_' ch '/1'], ['Sub_CM_' ch '/1']);
    add_line(dtp_sub, 'Gain_1_3/1', ['Sub_CM_' ch '/2']);
    add_line(dtp_sub, ['u' ch '_in/1'], ['Sub_u_' ch '/1']);
    add_line(dtp_sub, ['Sub_CM_' ch '/1'], ['Sub_u_' ch '/2']);
    add_line(dtp_sub, ['Sub_u_' ch '/1'], ['u' ch '_out/1']);
end
add_line(dtp_sub, 'Sum_CM/1', 'Gain_1_3/1');

% 接入顶层: M08_ThreePhase_Inverter(1..3) -> Deadtime_Plant_Distortion -> PMSM_3Phase_Plant(1..3)
ph_m8  = get_param([dst '/M08_ThreePhase_Inverter'], 'PortHandles');
ph_pms = get_param([dst '/PMSM_3Phase_Plant'], 'PortHandles');
ph_dtp = get_param(dtp_sub, 'PortHandles');
for k = 1:3
    ch = ph_names{k};
    l_u = get_param(ph_pms.Inport(k), 'Line');
    src_u = get_param(l_u, 'SrcPortHandle');
    delete_line(l_u);
    add_line(dst, src_u, ph_dtp.Inport(2*k-1), 'autorouting', 'on');
    add_line(dst, ph_dtp.Outport(k), ph_pms.Inport(k), 'autorouting', 'on');
    % 物理相电流极性直接来自 Goto_ia/ib/ic
    fr_nm = ['From_i' ch '_dtp'];
    add_block('simulink/Signal Routing/From', [dst '/' fr_nm], 'GotoTag', ['i' ch], 'Position', [960 220+k*22 1005 236+k*22]);
    ph_fr = get_param([dst '/' fr_nm], 'PortHandles');
    add_line(dst, ph_fr.Outport(1), ph_dtp.Inport(2*k), 'autorouting', 'on');
end

%% =========================================================================
%  模块 2b: Deadtime_Compensator (插在 M03_InvPark -> UnitDelay 之间, 10 kHz single)
%  =========================================================================
dtc_sub = [dst '/Deadtime_Compensator'];
add_block('built-in/SubSystem', dtc_sub, 'Position', [705 120 795 220], 'BackgroundColor', '[0.90 0.96 1.00]');
add_block('built-in/Inport',  [dtc_sub '/ual_in'],  'Position', [30 40 60 54],  'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
add_block('built-in/Inport',  [dtc_sub '/ube_in'],  'Position', [30 85 60 99],  'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
add_block('built-in/Outport', [dtc_sub '/ual_out'], 'Position', [520 40 550 54]);
add_block('built-in/Outport', [dtc_sub '/ube_out'], 'Position', [520 85 550 99]);

for k = 1:3
    y = 145 + (k-1)*65;
    ch = ph_names{k};
    add_block('built-in/Inport', [dtc_sub '/i' ch '_fb'], 'Position', [30 y 60 y+14], 'SampleTime', 'Ts_cur', 'OutDataTypeStr', 'single');
    add_block('simulink/Math Operations/Gain', [dtc_sub '/G_band_' ch], 'Gain', 'single(1)/I_dt_comp_band', 'OutDataTypeStr', 'single', 'Position', [100 y-6 150 y+20]);
    add_block('simulink/Discontinuities/Saturation', [dtc_sub '/Sat_c_' ch], 'UpperLimit', 'single(1)', 'LowerLimit', 'single(-1)', 'OutDataTypeStr', 'single', 'Position', [175 y-6 205 y+20]);
    add_block('simulink/Math Operations/Gain', [dtc_sub '/G_comp_' ch], 'Gain', 'k_dt_comp * V_dead_g4', 'OutDataTypeStr', 'single', 'Position', [230 y-6 285 y+20]);
    add_line(dtc_sub, ['i' ch '_fb/1'], ['G_band_' ch '/1']);
    add_line(dtc_sub, ['G_band_' ch '/1'], ['Sat_c_' ch '/1']);
    add_line(dtc_sub, ['Sat_c_' ch '/1'], ['G_comp_' ch '/1']);
end
% Clarke 2/3 将 (dua, dub, duc) 映射到 (dual, dube)
add_block('simulink/Math Operations/Gain', [dtc_sub '/G_m05b'], 'Gain', 'single(-0.5)', 'OutDataTypeStr', 'single', 'Position', [315 204 350 226]);
add_block('simulink/Math Operations/Gain', [dtc_sub '/G_m05c'], 'Gain', 'single(-0.5)', 'OutDataTypeStr', 'single', 'Position', [315 269 350 291]);
add_block('simulink/Math Operations/Sum',  [dtc_sub '/Sum_dal'], 'Inputs', '+++', 'OutDataTypeStr', 'single', 'Position', [375 150 400 195]);
add_block('simulink/Math Operations/Gain', [dtc_sub '/G_2_3'], 'Gain', 'single(2/3)', 'OutDataTypeStr', 'single', 'Position', [420 160 455 184]);
add_block('simulink/Math Operations/Sum',  [dtc_sub '/Sub_bc'], 'Inputs', '+-', 'OutDataTypeStr', 'single', 'Position', [375 230 400 265]);
add_block('simulink/Math Operations/Gain', [dtc_sub '/G_iS3'], 'Gain', 'single(1/sqrt(3))', 'OutDataTypeStr', 'single', 'Position', [420 236 455 260]);
add_block('simulink/Math Operations/Sum',  [dtc_sub '/Add_ual'], 'Inputs', '++', 'OutDataTypeStr', 'single', 'Position', [475 35 500 65]);
add_block('simulink/Math Operations/Sum',  [dtc_sub '/Add_ube'], 'Inputs', '++', 'OutDataTypeStr', 'single', 'Position', [475 80 500 110]);

add_line(dtc_sub, 'G_comp_a/1', 'Sum_dal/1');
add_line(dtc_sub, 'G_comp_b/1', 'G_m05b/1'); add_line(dtc_sub, 'G_m05b/1', 'Sum_dal/2');
add_line(dtc_sub, 'G_comp_c/1', 'G_m05c/1'); add_line(dtc_sub, 'G_m05c/1', 'Sum_dal/3');
add_line(dtc_sub, 'Sum_dal/1',  'G_2_3/1');
add_line(dtc_sub, 'G_comp_b/1', 'Sub_bc/1'); add_line(dtc_sub, 'G_comp_c/1', 'Sub_bc/2');
add_line(dtc_sub, 'Sub_bc/1',   'G_iS3/1');
add_line(dtc_sub, 'ual_in/1', 'Add_ual/1'); add_line(dtc_sub, 'G_2_3/1', 'Add_ual/2');
add_line(dtc_sub, 'ube_in/1', 'Add_ube/1'); add_line(dtc_sub, 'G_iS3/1', 'Add_ube/2');
add_line(dtc_sub, 'Add_ual/1', 'ual_out/1'); add_line(dtc_sub, 'Add_ube/1', 'ube_out/1');

% 接入顶层: M03_InvPark -> Deadtime_Compensator -> UnitDelay_ual/ube
ph_ip  = get_param([dst '/M03_InvPark'], 'PortHandles');
ph_ual = get_param([dst '/UnitDelay_ual'], 'PortHandles');
ph_ube = get_param([dst '/UnitDelay_ube'], 'PortHandles');
ph_dtc = get_param(dtc_sub, 'PortHandles');
delete_line(get_param(ph_ip.Outport(1), 'Line'));
delete_line(get_param(ph_ip.Outport(2), 'Line'));
add_line(dst, ph_ip.Outport(1), ph_dtc.Inport(1), 'autorouting', 'on');
add_line(dst, ph_ip.Outport(2), ph_dtc.Inport(2), 'autorouting', 'on');
add_line(dst, ph_dtc.Outport(1), ph_ual.Inport(1), 'autorouting', 'on');
add_line(dst, ph_dtc.Outport(2), ph_ube.Inport(1), 'autorouting', 'on');
% 补偿用相电流直接取自 ADC_12bit_Chain 输出 (真实板卡上也是用 ADC 采回来的电流判断极性!)
for k = 1:3
    add_line(dst, ph_adc.Outport(k), ph_dtc.Inport(2+k), 'autorouting', 'on');
end

%% =========================================================================
%  模块 3: Encoder_12bit_Speed (12 位角度量化 + 1 kHz M 法差分测速 + 50 Hz LPF)
%  =========================================================================
enc_sub = [dst '/Encoder_12bit_Speed'];
add_block('built-in/SubSystem', enc_sub, 'Position', [100 320 220 400], 'BackgroundColor', '[0.93 0.96 1.00]');
add_block('built-in/Inport',  [enc_sub '/n_true_in'], 'Position', [30 50 60 64]);
add_block('built-in/Outport', [enc_sub '/n_fb_out'],  'Position', [640 50 670 64]);

% 理想分支 (1 kHz ZOH)
add_block('simulink/Discrete/Zero-Order Hold', [enc_sub '/ZOH_ideal'], 'SampleTime', 'Ts_spd', 'Position', [110 20 140 46]);
% 编码器角度积分 (连续积分真实角速度 -> 1 kHz 采样 -> 12 位量化 2*pi/4096 -> 1 kHz 差分测速)
add_block('simulink/Math Operations/Gain', [enc_sub '/G_r2rad'], 'Gain', 'pi/30', 'Position', [100 80 140 106]);
add_block('simulink/Continuous/Integrator', [enc_sub '/Int_thm'], 'InitialCondition', '0', 'Position', [165 80 195 106]);
add_block('simulink/Discrete/Zero-Order Hold', [enc_sub '/ZOH_enc'], 'SampleTime', 'Ts_spd', 'Position', [220 80 250 106]);
add_block('simulink/Discontinuities/Quantizer', [enc_sub '/Quant_enc'], 'QuantizationInterval', 'enc_q_rad', 'Position', [275 80 305 106]);
add_block('simulink/Discrete/Difference', [enc_sub '/Diff_thm'], 'ICPrevInput', '0', 'Position', [330 80 365 106]);
add_block('simulink/Math Operations/Gain', [enc_sub '/G_d2rpm'], 'Gain', '(1/Ts_spd)*(30/pi)', 'Position', [390 80 445 106]);
add_block('simulink/Signal Attributes/Data Type Conversion', [enc_sub '/DTC_raw'], 'OutDataTypeStr', 'single', 'Position', [465 80 500 106]);

% 1 kHz 一阶低通滤波: y[k] = y[k-1] + alpha*(x[k] - y[k-1])
add_block('simulink/Math Operations/Sum',  [enc_sub '/Sum_lpf1'], 'Inputs', '+-', 'OutDataTypeStr', 'single', 'Position', [340 155 365 185]);
add_block('simulink/Math Operations/Gain', [enc_sub '/G_alpha'], 'Gain', 'alpha_spd_lpf', 'OutDataTypeStr', 'single', 'Position', [390 157 440 183]);
add_block('simulink/Math Operations/Sum',  [enc_sub '/Sum_lpf2'], 'Inputs', '++', 'OutDataTypeStr', 'single', 'Position', [465 155 490 185]);
add_block('simulink/Discrete/Unit Delay',  [enc_sub '/UD_lpf'], 'SampleTime', 'Ts_spd', 'InitialCondition', 'single(0)', 'Position', [405 205 435 230]);

% LPF 开关 (en_spd_lpf) & 编码器总开关 (en_encoder)
add_block('simulink/Commonly Used Blocks/Constant', [enc_sub '/En_LPF'], 'Value', 'single(en_spd_lpf)', 'SampleTime', 'Ts_spd', 'OutDataTypeStr', 'single', 'Position', [465 245 520 265]);
add_block('simulink/Signal Routing/Switch', [enc_sub '/Sw_LPF'], 'Criteria', 'u2 > Threshold', 'Threshold', 'single(0.5)', 'Position', [530 140 555 180]);
add_block('simulink/Commonly Used Blocks/Constant', [enc_sub '/En_ENC'], 'Value', 'single(en_encoder)', 'SampleTime', 'Ts_spd', 'OutDataTypeStr', 'single', 'Position', [520 20 570 40]);
add_block('simulink/Signal Attributes/Data Type Conversion', [enc_sub '/DTC_id'], 'OutDataTypeStr', 'single', 'Position', [465 20 500 46]);
add_block('simulink/Signal Routing/Switch', [enc_sub '/Sw_ENC'], 'Criteria', 'u2 > Threshold', 'Threshold', 'single(0.5)', 'Position', [585 40 610 80]);

add_line(enc_sub, 'n_true_in/1', 'ZOH_ideal/1');
add_line(enc_sub, 'ZOH_ideal/1', 'DTC_id/1');
add_line(enc_sub, 'n_true_in/1', 'G_r2rad/1');
add_line(enc_sub, 'G_r2rad/1',   'Int_thm/1');
add_line(enc_sub, 'Int_thm/1',   'ZOH_enc/1');
add_line(enc_sub, 'ZOH_enc/1',   'Quant_enc/1');
add_line(enc_sub, 'Quant_enc/1', 'Diff_thm/1');
add_line(enc_sub, 'Diff_thm/1',  'G_d2rpm/1');
add_line(enc_sub, 'G_d2rpm/1',   'DTC_raw/1');

add_line(enc_sub, 'DTC_raw/1',  'Sum_lpf1/1');
add_line(enc_sub, 'UD_lpf/1',   'Sum_lpf1/2');
add_line(enc_sub, 'Sum_lpf1/1', 'G_alpha/1');
add_line(enc_sub, 'G_alpha/1',  'Sum_lpf2/1');
add_line(enc_sub, 'UD_lpf/1',   'Sum_lpf2/2');
add_line(enc_sub, 'Sum_lpf2/1', 'UD_lpf/1');

add_line(enc_sub, 'Sum_lpf2/1', 'Sw_LPF/1');
add_line(enc_sub, 'En_LPF/1',   'Sw_LPF/2');
add_line(enc_sub, 'DTC_raw/1',  'Sw_LPF/3');

add_line(enc_sub, 'Sw_LPF/1',  'Sw_ENC/1');
add_line(enc_sub, 'En_ENC/1',  'Sw_ENC/2');
add_line(enc_sub, 'DTC_id/1',  'Sw_ENC/3');
add_line(enc_sub, 'Sw_ENC/1',  'n_fb_out/1');

% 接入顶层: 替换 DTC_From_n_spd -> Encoder_12bit_Speed, 并新增 Out_n_enc (第 8 个 Outport) 便于观察测速波形
ph_fn   = get_param([dst '/From_n_spd'], 'PortHandles');
ph_dn   = get_param([dst '/DTC_From_n_spd'], 'PortHandles');
ph_enc  = get_param(enc_sub, 'PortHandles');
delete_line(get_param(ph_fn.Outport(1), 'Line'));
l_dn = get_param(ph_dn.Outport(1), 'Line');
dst_dn = get_param(l_dn, 'DstPortHandle');
delete_line(l_dn);
delete_block([dst '/DTC_From_n_spd']);
add_line(dst, ph_fn.Outport(1), ph_enc.Inport(1), 'autorouting', 'on');
for j = 1:numel(dst_dn)
    if dst_dn(j) ~= -1, add_line(dst, ph_enc.Outport(1), dst_dn(j), 'autorouting', 'on'); end
end
add_block('built-in/Outport', [dst '/Out_n_enc'], 'Port', '8', 'Position', [250 353 280 367]);
ph_o8 = get_param([dst '/Out_n_enc'], 'PortHandles');
add_line(dst, ph_enc.Outport(1), ph_o8.Inport(1), 'autorouting', 'on');

set_param(dst, 'StopTime', '0.35');
save_system(dst, dst_file);
fprintf('成功构建并保存: %s\n', dst_file);
fprintf('Fcn 模块数量: %d\n', numel(find_system(dst, 'BlockType', 'Fcn')));
