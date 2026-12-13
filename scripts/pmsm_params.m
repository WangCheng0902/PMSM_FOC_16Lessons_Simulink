%% PMSM 矢量控制学习项目 — 统一教学用电机参数 (对标袁雷教材标准 SPMSM 参数)
% 适用于第 1 课至第 16 课的逐层建模与验证
% 电机类型: 表贴式永磁同步电机 (SPMSM, Ld = Lq)

%% 1. 电气参数 (与袁雷《现代永磁同步电机控制原理及MATLAB仿真》一致)
pn    = 4;          % 极对数 (pole pairs)
Rs    = 2.875;      % 定子相电阻 [Ohm]
Ld    = 8.5e-3;     % d轴电感 [H]
Lq    = 8.5e-3;     % q轴电感 [H] (表贴式 Ld = Lq)
psi_f = 0.175;      % 永磁体磁链 [Wb]

%% 2. 机械参数
J     = 0.001;      % 等效转动惯量 [kg*m^2]
B     = 0.008;      % 黏性摩擦系数 [N*m*s/rad]

%% 3. 电源与额定参考工作点
Udc      = 311;     % 直流母线电压 [V] (对应 220V 单相整流)
n_rated  = 1000;    % 参考测试转速 [rpm]
Te_rated = 2.0;     % 参考测试转矩 [N*m]
I_max    = 15;      % 最大相电流限幅 [A]

%% 4. 派生常用物理常数
Kt    = 1.5 * pn * psi_f;  % 转矩常数 [N*m/A], Kt = 1.05 N*m/A
tau_e = Ld / Rs;           % 电气时间常数 [s], 约 2.96 ms
tau_m = J / B;             % 机械时间常数 [s], 0.125 s
U_max = Udc / sqrt(3);     % SVPWM 线性区最大相电压幅值 [V], 约 179.56 V

%% 5. 电流内环 PI 参数 (第 9~16 课共用, 零极点对消/带宽法整定)
wcc   = 1000;              % 期望电流环闭环带宽 [rad/s] (~159 Hz, 时间常数 1 ms)
Kp_id = Ld * wcc;          % d轴电流环比例增益 [V/A], 8.5
Ki_id = Rs * wcc;          % d轴电流环积分增益 [V/(A*s)], 2875
Kp_iq = Lq * wcc;          % q轴电流环比例增益 [V/A], 8.5
Ki_iq = Rs * wcc;          % q轴电流环积分增益 [V/(A*s)], 2875

%% 6. 转速外环 PI 参数 (第 11~16 课共用, 带宽法 + 对称最优 h=5 整定)
wcs    = 200;              % 期望转速环带宽 [rad/s] (wcc/5, 保证内外环 5 倍频带分离)
h_spd  = 5;                % 中频宽比 (典II型对称最优标准取 h=5)
Kp_spd = J * wcs / Kt;     % 转速环比例增益 [A/(rad/s)], 约 0.1905
Ki_spd = Kp_spd * wcs / h_spd; % 转速环积分增益 [A/(rad/s*s)], 约 7.619
Kb_spd = Ki_spd / Kp_spd;  % 反计算抗饱和反馈增益 [1/s], 40

fprintf('PMSM 标准参数已加载: pn=%d, Rs=%.3f Ohm, Ld=Lq=%.1f mH, psi_f=%.3f Wb, J=%.4f, B=%.4f, Kt=%.2f N*m/A, tau_m=%.3f s\n', ...
    pn, Rs, Ld*1e3, psi_f, J, B, Kt, tau_m);
