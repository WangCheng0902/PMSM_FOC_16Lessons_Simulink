%% 参考袁雷教材配色与经典双层回字形布局，统一美化整理第 11~15 课 Simulink 模型
% 配色规范 (对标袁雷 PMSM_PI_decomposition.slx):
%   - 电机本体 / 机械模型 / 定子RL负载 : lightBlue
%   - 三相逆变器 M08 / 理想三相源      : green
%   - 直流母线 Udc                     : gray
%   - 调制器 SVPWM / SPWM              : [1.0 0.97 0.78] (浅暖黄)
%   - 控制器 M06 转速环 / M05 电流环   : [1.0 0.92 0.80] (浅杏色)
%   - 坐标变换 M03 (Clarke/Park/Inv)   : white + DropShadow
%   - 所有主功能子系统开启 DropShadow = 'on'，画布纯白，线路正交无交叉

cd(fileparts(mfilename('fullpath')));
pmsm_params;
prev_dir = fullfile(pwd, 'reports', 'preview', 'styled');
if ~exist(prev_dir, 'dir'), mkdir(prev_dir); end

C_MOTOR = 'lightBlue';
C_INV   = 'green';
C_DC    = 'gray';
C_CTRL  = '[1.0 0.92 0.80]';
C_MOD   = '[1.0 0.97 0.78]';
C_XFORM = 'white';

%% ===== Helper: Re-route all lines cleanly in a system =====
reroute_all = @(sys) arrayfun(@(h) set_param(h, 'Points', get_param(h, 'Points')), ...
    find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line'));

%% =====================================================================
%% 1. L11_Speed_Loop_PI.slx (单行清晰前向 + 底部简洁回环)
%% =====================================================================
m11 = 'L11_Speed_Loop_PI';
load_system(m11);
set_param(m11, 'ScreenColor', 'white');
set_param([m11 '/Step_Start'],        'Position', [35  75  70 105]);
set_param([m11 '/Step_Down'],         'Position', [35 130  70 160]);
set_param([m11 '/Sum_SpeedRef'],      'Position', [115 90 140 145]);
set_param([m11 '/M06_Speed_PI'],      'Position', [215 90 355 180], 'BackgroundColor', C_CTRL,  'DropShadow', 'on');
set_param([m11 '/M05_CurrLoop_Equiv'],'Position', [425 90 565 180], 'BackgroundColor', C_CTRL,  'DropShadow', 'on');
set_param([m11 '/Load_Torque_TL'],    'Position', [545 225 580 255]);
set_param([m11 '/M01_Mechanical_Model'],'Position',[645 95 795 190], 'BackgroundColor', C_MOTOR, 'DropShadow', 'on');
set_param([m11 '/Mux_Speed'],         'Position', [865 60 870 105], 'BackgroundColor', 'black');
set_param([m11 '/Scope_Speed_rpm'],   'Position', [920 65 960 100]);
set_param([m11 '/Scope_iq_and_Te'],   'Position', [920 130 960 170]);
set_param([m11 '/Out_n_ref'],         'Position', [925 215 955 229]);
set_param([m11 '/Out_n_act'],         'Position', [925 250 955 264]);
set_param([m11 '/Out_iq_ref'],        'Position', [925 285 955 299]);
set_param([m11 '/Out_Te'],            'Position', [925 320 955 334]);

% Re-route lines cleanly by deleting and re-adding top-level lines
lines11 = find_system(m11, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
delete_line(lines11);
add_line(m11, 'Step_Start/1',         'Sum_SpeedRef/1',       'autorouting', 'on');
add_line(m11, 'Step_Down/1',          'Sum_SpeedRef/2',       'autorouting', 'on');
add_line(m11, 'Sum_SpeedRef/1',       'M06_Speed_PI/1',       'autorouting', 'on');
add_line(m11, 'M06_Speed_PI/1',       'M05_CurrLoop_Equiv/1', 'autorouting', 'on');
add_line(m11, 'M05_CurrLoop_Equiv/1', 'M01_Mechanical_Model/1','autorouting','on');
add_line(m11, 'Load_Torque_TL/1',     'M01_Mechanical_Model/2','autorouting','on');
add_line(m11, 'M01_Mechanical_Model/1','M06_Speed_PI/2',      'autorouting', 'on');
add_line(m11, 'Sum_SpeedRef/1',       'Mux_Speed/1',          'autorouting', 'on');
add_line(m11, 'M01_Mechanical_Model/1','Mux_Speed/2',         'autorouting', 'on');
add_line(m11, 'Mux_Speed/1',          'Scope_Speed_rpm/1',    'autorouting', 'on');
add_line(m11, 'M06_Speed_PI/1',       'Scope_iq_and_Te/1',    'autorouting', 'on');
add_line(m11, 'M05_CurrLoop_Equiv/1', 'Scope_iq_and_Te/2',    'autorouting', 'on');
add_line(m11, 'Sum_SpeedRef/1',       'Out_n_ref/1',          'autorouting', 'on');
add_line(m11, 'M01_Mechanical_Model/1','Out_n_act/1',         'autorouting', 'on');
add_line(m11, 'M06_Speed_PI/1',       'Out_iq_ref/1',         'autorouting', 'on');
add_line(m11, 'M05_CurrLoop_Equiv/1', 'Out_Te/1',             'autorouting', 'on');
save_system(m11);
print(['-s' m11], '-dpng', '-r130', fullfile(prev_dir, 'L11_styled.png'));
close_system(m11, 0);

%% =====================================================================
%% 2. L12_DualLoop_FOC_Level4.slx (袁雷经典双层回字形: 上排控制 -> 右中功率+电机 -> 底部反馈)
%% =====================================================================
m12 = 'L12_DualLoop_FOC_Level4';
load_system(m12);
set_param(m12, 'ScreenColor', 'white');
set_param([m12 '/Step_Start'],              'Position', [35  70  70 100]);
set_param([m12 '/Step_Reverse'],            'Position', [35 120  70 150]);
set_param([m12 '/Sum_SpeedRef'],            'Position', [110 82 135 137]);
set_param([m12 '/M06_Speed_PI'],            'Position', [195 85 320 175], 'BackgroundColor', C_CTRL,  'DropShadow', 'on');
set_param([m12 '/id_ref_zero'],             'Position', [350 75 385 100]);
set_param([m12 '/M05_Current_PI_Decoupled'],'Position', [425 75 565 215], 'BackgroundColor', C_CTRL,  'DropShadow', 'on');
set_param([m12 '/M03_Ideal_3Phase_Source'], 'Position', [650 85 780 195], 'BackgroundColor', C_INV,   'DropShadow', 'on');
set_param([m12 '/Load_Torque_TL'],          'Position', [770 250 805 280]);
set_param([m12 '/PMSM_3Phase_Plant'],       'Position', [860 95 1010 265],'BackgroundColor', C_MOTOR, 'DropShadow', 'on');
set_param([m12 '/M03_Clarke_Park_Feedback'],'Position', [520 330 660 415],'Orientation','left','BackgroundColor',C_XFORM,'DropShadow','on');

set_param([m12 '/Mux_Speed'],               'Position', [1090  55 1095  95], 'BackgroundColor', 'black');
set_param([m12 '/Mux_idq'],                 'Position', [1090 120 1095 160], 'BackgroundColor', 'black');
set_param([m12 '/Scope_FOC_Overview'],      'Position', [1155  75 1205 185]);
set_param([m12 '/Out_n_ref'],               'Position', [1165 225 1195 239]);
set_param([m12 '/Out_n_act'],               'Position', [1165 260 1195 274]);
set_param([m12 '/Out_idq'],                 'Position', [1165 295 1195 309]);
set_param([m12 '/Out_iabc'],                'Position', [1165 330 1195 344]);
set_param([m12 '/Out_Te'],                  'Position', [1165 365 1195 379]);

lines12 = find_system(m12, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
delete_line(lines12);
add_line(m12, 'Step_Start/1',               'Sum_SpeedRef/1',             'autorouting', 'on');
add_line(m12, 'Step_Reverse/1',             'Sum_SpeedRef/2',             'autorouting', 'on');
add_line(m12, 'Sum_SpeedRef/1',             'M06_Speed_PI/1',             'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/2',        'M06_Speed_PI/2',             'autorouting', 'on');
add_line(m12, 'id_ref_zero/1',              'M05_Current_PI_Decoupled/1', 'autorouting', 'on');
add_line(m12, 'M06_Speed_PI/1',             'M05_Current_PI_Decoupled/2', 'autorouting', 'on');
add_line(m12, 'M03_Clarke_Park_Feedback/1', 'M05_Current_PI_Decoupled/3', 'autorouting', 'on');
add_line(m12, 'M03_Clarke_Park_Feedback/2', 'M05_Current_PI_Decoupled/4', 'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/3',        'M05_Current_PI_Decoupled/5', 'autorouting', 'on');
add_line(m12, 'M05_Current_PI_Decoupled/1', 'M03_Ideal_3Phase_Source/1',  'autorouting', 'on');
add_line(m12, 'M05_Current_PI_Decoupled/2', 'M03_Ideal_3Phase_Source/2',  'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/4',        'M03_Ideal_3Phase_Source/3',  'autorouting', 'on');
add_line(m12, 'M03_Ideal_3Phase_Source/1',  'PMSM_3Phase_Plant/1',        'autorouting', 'on');
add_line(m12, 'Load_Torque_TL/1',           'PMSM_3Phase_Plant/2',        'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/1',        'M03_Clarke_Park_Feedback/1', 'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/4',        'M03_Clarke_Park_Feedback/2', 'autorouting', 'on');
add_line(m12, 'Sum_SpeedRef/1',             'Mux_Speed/1',                'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/2',        'Mux_Speed/2',                'autorouting', 'on');
add_line(m12, 'M03_Clarke_Park_Feedback/1', 'Mux_idq/1',                  'autorouting', 'on');
add_line(m12, 'M03_Clarke_Park_Feedback/2', 'Mux_idq/2',                  'autorouting', 'on');
add_line(m12, 'Mux_Speed/1',                'Scope_FOC_Overview/1',       'autorouting', 'on');
add_line(m12, 'Mux_idq/1',                  'Scope_FOC_Overview/2',       'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/1',        'Scope_FOC_Overview/3',       'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/5',        'Scope_FOC_Overview/4',       'autorouting', 'on');
add_line(m12, 'Sum_SpeedRef/1',             'Out_n_ref/1',                'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/2',        'Out_n_act/1',                'autorouting', 'on');
add_line(m12, 'Mux_idq/1',                  'Out_idq/1',                  'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/1',        'Out_iabc/1',                 'autorouting', 'on');
add_line(m12, 'PMSM_3Phase_Plant/5',        'Out_Te/1',                   'autorouting', 'on');
save_system(m12);
print(['-s' m12], '-dpng', '-r130', fullfile(prev_dir, 'L12_styled.png'));
close_system(m12, 0);

%% =====================================================================
%% 3. L13_ThreePhase_Inverter_M08.slx (SPWM 浅黄 -> M08 绿色 + Udc 灰色 -> RL 浅蓝)
%% =====================================================================
m13 = 'L13_ThreePhase_Inverter_M08';
load_system(m13);
set_param(m13, 'ScreenColor', 'white');
set_param([m13 '/SPWM_10kHz_TestGen'],     'Position', [45  60 190 175], 'BackgroundColor', C_MOD,   'DropShadow', 'on');
set_param([m13 '/DC_Bus_Udc'],             'Position', [130 205 180 235],'BackgroundColor', C_DC);
set_param([m13 '/M08_ThreePhase_Inverter'],'Position', [270 60 420 225], 'BackgroundColor', C_INV,   'DropShadow', 'on');
set_param([m13 '/Stator_RL_Load'],         'Position', [505 60 645 170], 'BackgroundColor', C_MOTOR, 'DropShadow', 'on');
set_param([m13 '/Mux_iabc'],               'Position', [715 70 720 155], 'BackgroundColor', 'black');
set_param([m13 '/Scope_Inverter'],         'Position', [790 65 840 175]);
set_param([m13 '/Out_ua'],                 'Position', [795 210 825 224]);
set_param([m13 '/Out_uab'],                'Position', [795 245 825 259]);
set_param([m13 '/Out_uNo'],                'Position', [795 280 825 294]);
set_param([m13 '/Out_iabc'],               'Position', [795 315 825 329]);

lines13 = find_system(m13, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
delete_line(lines13);
add_line(m13, 'SPWM_10kHz_TestGen/1',      'M08_ThreePhase_Inverter/1', 'autorouting', 'on');
add_line(m13, 'SPWM_10kHz_TestGen/2',      'M08_ThreePhase_Inverter/2', 'autorouting', 'on');
add_line(m13, 'SPWM_10kHz_TestGen/3',      'M08_ThreePhase_Inverter/3', 'autorouting', 'on');
add_line(m13, 'DC_Bus_Udc/1',              'M08_ThreePhase_Inverter/4', 'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/1', 'Stator_RL_Load/1',          'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/2', 'Stator_RL_Load/2',          'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/3', 'Stator_RL_Load/3',          'autorouting', 'on');
add_line(m13, 'Stator_RL_Load/1',          'Mux_iabc/1',                'autorouting', 'on');
add_line(m13, 'Stator_RL_Load/2',          'Mux_iabc/2',                'autorouting', 'on');
add_line(m13, 'Stator_RL_Load/3',          'Mux_iabc/3',                'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/5', 'Scope_Inverter/1',          'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/1', 'Scope_Inverter/2',          'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/4', 'Scope_Inverter/3',          'autorouting', 'on');
add_line(m13, 'Mux_iabc/1',                'Scope_Inverter/4',          'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/1', 'Out_ua/1',                  'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/5', 'Out_uab/1',                 'autorouting', 'on');
add_line(m13, 'M08_ThreePhase_Inverter/4', 'Out_uNo/1',                 'autorouting', 'on');
add_line(m13, 'Mux_iabc/1',                'Out_iabc/1',                'autorouting', 'on');
save_system(m13);
print(['-s' m13], '-dpng', '-r130', fullfile(prev_dir, 'L13_styled.png'));
close_system(m13, 0);

%% =====================================================================
%% 4. L14_SVPWM_Modulator_M07.slx (M07 浅黄 -> M08 绿色 + Udc 灰色 -> RL 浅蓝)
%% =====================================================================
m14 = 'L14_SVPWM_Modulator_M07';
load_system(m14);
set_param(m14, 'ScreenColor', 'white');
set_param([m14 '/u_alpha_ref'],            'Position', [45  65  80  95]);
set_param([m14 '/u_beta_ref'],             'Position', [45 120  80 150]);
set_param([m14 '/DC_Bus_Udc'],             'Position', [45 185  95 215], 'BackgroundColor', C_DC);
set_param([m14 '/M07_SVPWM'],              'Position', [175 60 320 215], 'BackgroundColor', C_MOD,   'DropShadow', 'on');
set_param([m14 '/M08_ThreePhase_Inverter'],'Position', [405 60 555 225], 'BackgroundColor', C_INV,   'DropShadow', 'on');
set_param([m14 '/Term_uNo'],               'Position', [585 168 605 184]);
set_param([m14 '/Term_uab'],               'Position', [585 200 605 216]);
set_param([m14 '/Stator_RL_Load'],         'Position', [645 60 785 170], 'BackgroundColor', C_MOTOR, 'DropShadow', 'on');
set_param([m14 '/Mux_iabc'],               'Position', [850 70 855 155], 'BackgroundColor', 'black');
set_param([m14 '/Scope_SVPWM'],            'Position', [920 65 965 165]);
set_param([m14 '/Out_m_saddle'],           'Position', [925 210 955 224]);
set_param([m14 '/Out_ua'],                 'Position', [925 245 955 259]);
set_param([m14 '/Out_iabc'],               'Position', [925 280 955 294]);

lines14 = find_system(m14, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
delete_line(lines14);
add_line(m14, 'u_alpha_ref/1',             'M07_SVPWM/1',               'autorouting', 'on');
add_line(m14, 'u_beta_ref/1',              'M07_SVPWM/2',               'autorouting', 'on');
add_line(m14, 'DC_Bus_Udc/1',              'M07_SVPWM/3',               'autorouting', 'on');
add_line(m14, 'M07_SVPWM/1',               'M08_ThreePhase_Inverter/1', 'autorouting', 'on');
add_line(m14, 'M07_SVPWM/2',               'M08_ThreePhase_Inverter/2', 'autorouting', 'on');
add_line(m14, 'M07_SVPWM/3',               'M08_ThreePhase_Inverter/3', 'autorouting', 'on');
add_line(m14, 'DC_Bus_Udc/1',              'M08_ThreePhase_Inverter/4', 'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/1', 'Stator_RL_Load/1',          'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/2', 'Stator_RL_Load/2',          'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/3', 'Stator_RL_Load/3',          'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/4', 'Term_uNo/1',                'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/5', 'Term_uab/1',                'autorouting', 'on');
add_line(m14, 'Stator_RL_Load/1',          'Mux_iabc/1',                'autorouting', 'on');
add_line(m14, 'Stator_RL_Load/2',          'Mux_iabc/2',                'autorouting', 'on');
add_line(m14, 'Stator_RL_Load/3',          'Mux_iabc/3',                'autorouting', 'on');
add_line(m14, 'M07_SVPWM/4',               'Scope_SVPWM/1',             'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/1', 'Scope_SVPWM/2',             'autorouting', 'on');
add_line(m14, 'Mux_iabc/1',                'Scope_SVPWM/3',             'autorouting', 'on');
add_line(m14, 'M07_SVPWM/4',               'Out_m_saddle/1',            'autorouting', 'on');
add_line(m14, 'M08_ThreePhase_Inverter/1', 'Out_ua/1',                  'autorouting', 'on');
add_line(m14, 'Mux_iabc/1',                'Out_iabc/1',                'autorouting', 'on');
save_system(m14);
print(['-s' m14], '-dpng', '-r130', fullfile(prev_dir, 'L14_styled.png'));
close_system(m14, 0);

%% =====================================================================
%% 5. L15_Full_Switching_FOC_Level5.slx (袁雷经典配色 + 宽松间距零碰边三区布局!)
%% =====================================================================
m15 = 'L15_Full_Switching_FOC_Level5';
load_system(m15);
set_param(m15, 'ScreenColor', 'white');

% 统一配色 + DropShadow + 宽松间距 (解决之前 theta_e 与 DC_Bus_Udc 贴边)
set_param([m15 '/M06_Speed_PI'],             'Position', [200  95 320 185], 'BackgroundColor', C_CTRL,  'DropShadow', 'on');
set_param([m15 '/id_ref_zero'],              'Position', [360  82 395 106]);
set_param([m15 '/From_id'],                  'Position', [355 144 405 162]);
set_param([m15 '/From_iq'],                  'Position', [355 174 405 192]);
set_param([m15 '/From_we'],                  'Position', [355 204 405 222]);
set_param([m15 '/M05_Current_PI_Decoupled'], 'Position', [435  80 575 230], 'BackgroundColor', C_CTRL,  'DropShadow', 'on');

set_param([m15 '/From_th_ip'],               'Position', [605 182 660 200]);
set_param([m15 '/M03_InvPark'],              'Position', [685  80 785 215], 'BackgroundColor', C_XFORM, 'DropShadow', 'on');

set_param([m15 '/DC_Bus_Udc'],               'Position', [815 182 860 206], 'BackgroundColor', C_DC);
set_param([m15 '/M07_SVPWM'],                'Position', [890  80 1015 215],'BackgroundColor', C_MOD,   'DropShadow', 'on');
set_param([m15 '/Term_msad'],                'Position', [1035 190 1050 206]);

set_param([m15 '/M08_ThreePhase_Inverter'],  'Position', [1095  80 1230 225],'BackgroundColor', C_INV,  'DropShadow', 'on');
set_param([m15 '/Term_uNo'],                 'Position', [1250 170 1265 186]);
set_param([m15 '/Term_uab'],                 'Position', [1250 200 1265 216]);
set_param([m15 '/Goto_ua'],                  'Position', [1260  38 1310  56]);
set_param([m15 '/Load_Torque_TL'],           'Position', [1255 232 1290 258]);

set_param([m15 '/PMSM_3Phase_Plant'],        'Position', [1335  75 1490 255],'BackgroundColor', C_MOTOR,'DropShadow', 'on');
g_tags = {'ia', 'ib', 'ic', 'n_rpm', 'we', 'theta_e', 'Te'};
for k = 1:7
    yk = 80 + (k-1)*25;
    set_param([m15 '/Goto_' g_tags{k}], 'Position', [1540 yk 1605 yk+18]);
end

% 中下反馈区 (M03_Clarke_Park_FB)
set_param([m15 '/M03_Clarke_Park_FB'], 'Position', [685 320 830 420], 'BackgroundColor', C_XFORM, 'DropShadow', 'on');
set_param([m15 '/From_ia_fb'], 'Position', [870 324 925 342]);
set_param([m15 '/From_ib_fb'], 'Position', [870 349 925 367]);
set_param([m15 '/From_ic_fb'], 'Position', [870 374 925 392]);
set_param([m15 '/From_th_fb'], 'Position', [870 399 925 417]);
set_param([m15 '/Goto_id_fb'], 'Position', [585 335 640 353]);
set_param([m15 '/Goto_iq_fb'], 'Position', [585 385 640 403]);

% 右下观测区
set_param([m15 '/Mux_Speed'], 'BackgroundColor', 'black');
set_param([m15 '/Mux_idq'],   'BackgroundColor', 'black');
set_param([m15 '/Mux_iabc'],  'BackgroundColor', 'black');

% 重新路由 L15 全部连线确保正交零交叉
lines15 = find_system(m15, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
delete_line(lines15);
add_line(m15, 'Step_Start/1',   'Sum_SpeedRef/1', 'autorouting', 'on');
add_line(m15, 'Step_Reverse/1', 'Sum_SpeedRef/2', 'autorouting', 'on');
add_line(m15, 'Sum_SpeedRef/1', 'M06_Speed_PI/1', 'autorouting', 'on');
add_line(m15, 'Sum_SpeedRef/1', 'Goto_nref/1',    'autorouting', 'on');
add_line(m15, 'From_n_spd/1',   'M06_Speed_PI/2', 'autorouting', 'on');
add_line(m15, 'id_ref_zero/1',  'M05_Current_PI_Decoupled/1', 'autorouting', 'on');
add_line(m15, 'M06_Speed_PI/1', 'M05_Current_PI_Decoupled/2', 'autorouting', 'on');
add_line(m15, 'From_id/1',      'M05_Current_PI_Decoupled/3', 'autorouting', 'on');
add_line(m15, 'From_iq/1',      'M05_Current_PI_Decoupled/4', 'autorouting', 'on');
add_line(m15, 'From_we/1',      'M05_Current_PI_Decoupled/5', 'autorouting', 'on');
add_line(m15, 'M05_Current_PI_Decoupled/1', 'M03_InvPark/1', 'autorouting', 'on');
add_line(m15, 'M05_Current_PI_Decoupled/2', 'M03_InvPark/2', 'autorouting', 'on');
add_line(m15, 'From_th_ip/1',               'M03_InvPark/3', 'autorouting', 'on');
add_line(m15, 'M03_InvPark/1', 'M07_SVPWM/1', 'autorouting', 'on');
add_line(m15, 'M03_InvPark/2', 'M07_SVPWM/2', 'autorouting', 'on');
add_line(m15, 'DC_Bus_Udc/1',  'M07_SVPWM/3', 'autorouting', 'on');
add_line(m15, 'M07_SVPWM/4',   'Term_msad/1', 'autorouting', 'on');
add_line(m15, 'M07_SVPWM/1',  'M08_ThreePhase_Inverter/1', 'autorouting', 'on');
add_line(m15, 'M07_SVPWM/2',  'M08_ThreePhase_Inverter/2', 'autorouting', 'on');
add_line(m15, 'M07_SVPWM/3',  'M08_ThreePhase_Inverter/3', 'autorouting', 'on');
add_line(m15, 'DC_Bus_Udc/1', 'M08_ThreePhase_Inverter/4', 'autorouting', 'on');
add_line(m15, 'M08_ThreePhase_Inverter/4', 'Term_uNo/1', 'autorouting', 'on');
add_line(m15, 'M08_ThreePhase_Inverter/5', 'Term_uab/1', 'autorouting', 'on');
add_line(m15, 'M08_ThreePhase_Inverter/1', 'PMSM_3Phase_Plant/1', 'autorouting', 'on');
add_line(m15, 'M08_ThreePhase_Inverter/1', 'Goto_ua/1',           'autorouting', 'on');
add_line(m15, 'M08_ThreePhase_Inverter/2', 'PMSM_3Phase_Plant/2', 'autorouting', 'on');
add_line(m15, 'M08_ThreePhase_Inverter/3', 'PMSM_3Phase_Plant/3', 'autorouting', 'on');
add_line(m15, 'Load_Torque_TL/1',          'PMSM_3Phase_Plant/4', 'autorouting', 'on');
for k = 1:7
    add_line(m15, sprintf('PMSM_3Phase_Plant/%d', k), ['Goto_' g_tags{k} '/1'], 'autorouting', 'on');
end
add_line(m15, 'From_ia_fb/1', 'M03_Clarke_Park_FB/1', 'autorouting', 'on');
add_line(m15, 'From_ib_fb/1', 'M03_Clarke_Park_FB/2', 'autorouting', 'on');
add_line(m15, 'From_ic_fb/1', 'M03_Clarke_Park_FB/3', 'autorouting', 'on');
add_line(m15, 'From_th_fb/1', 'M03_Clarke_Park_FB/4', 'autorouting', 'on');
add_line(m15, 'M03_Clarke_Park_FB/1', 'Goto_id_fb/1', 'autorouting', 'on');
add_line(m15, 'M03_Clarke_Park_FB/2', 'Goto_iq_fb/1', 'autorouting', 'on');
add_line(m15, 'Mon_nref/1', 'Mux_Speed/1', 'autorouting', 'on');
add_line(m15, 'Mon_nact/1', 'Mux_Speed/2', 'autorouting', 'on');
add_line(m15, 'Mon_id/1',   'Mux_idq/1',   'autorouting', 'on');
add_line(m15, 'Mon_iq/1',   'Mux_idq/2',   'autorouting', 'on');
add_line(m15, 'Mon_ia/1',   'Mux_iabc/1',  'autorouting', 'on');
add_line(m15, 'Mon_ib/1',   'Mux_iabc/2',  'autorouting', 'on');
add_line(m15, 'Mon_ic/1',   'Mux_iabc/3',  'autorouting', 'on');
add_line(m15, 'Mux_Speed/1', 'Scope_Level5_FOC/1', 'autorouting', 'on');
add_line(m15, 'Mux_idq/1',   'Scope_Level5_FOC/2', 'autorouting', 'on');
add_line(m15, 'Mux_iabc/1',  'Scope_Level5_FOC/3', 'autorouting', 'on');
add_line(m15, 'Mon_Te/1',    'Scope_Level5_FOC/4', 'autorouting', 'on');
add_line(m15, 'Mon_nref/1',  'Out_n_ref/1', 'autorouting', 'on');
add_line(m15, 'Mon_nact/1',  'Out_n_act/1', 'autorouting', 'on');
add_line(m15, 'Mux_idq/1',   'Out_idq/1',   'autorouting', 'on');
add_line(m15, 'Mux_iabc/1',  'Out_iabc/1',  'autorouting', 'on');
add_line(m15, 'Mon_ua/1',    'Out_ua/1',    'autorouting', 'on');
add_line(m15, 'Mon_Te/1',    'Out_Te/1',    'autorouting', 'on');

save_system(m15);
open_system(m15);
set_param(m15, 'ZoomFactor', 'FitSystem');
print(['-s' m15], '-dpng', '-r130', fullfile(prev_dir, 'L15_styled.png'));

fprintf('All 5 models (L11~L15) restyled & saved successfully!\n');
