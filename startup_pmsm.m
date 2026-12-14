%% PMSM_FOC_16Lessons_Simulink — 一键环境初始化脚本
% 运行本脚本即可自动将 models/ 与 scripts/ 加入 MATLAB 路径并加载统一电机参数

proj_root = fileparts(mfilename('fullpath'));
set_param(0, 'ErrorIfLoadNewModel', 'off'); % 跨版本兼容 (R2023b/R2024b/R2025b 无损打开)
addpath(fullfile(proj_root, 'models'));
addpath(fullfile(proj_root, 'scripts'));
pmsm_params;

fprintf('[startup_pmsm] 项目路径已就绪: %s\n', proj_root);
fprintf('[startup_pmsm] 提示: 可直接运行 open_system(''L15_Full_Switching_FOC_Level5'') 或 L15_comprehensive_stress_test\n');
