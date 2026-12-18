# 永磁同步电机矢量控制（PMSM FOC）16 课白箱建模与仿真项目

本项目完整记录从零开始的 **16 课永磁同步电机矢量控制（FOC）五级渐进白箱建模、仿真验证与纯黑白 LaTeX 报告体系**，统一采用标准 SPMSM 参数（$p_n=4,\ R_s=2.875~\Omega,\ L_d=L_q=8.5~\mathrm{mH},\ \psi_f=0.175~\mathrm{Wb},\ J=0.001~\mathrm{kg\cdot m^2},\ B=0.008~\mathrm{N\cdot m\cdot s/rad},\ U_{dc}=311~\mathrm{V}$）。

## 目录结构

```text
PMSM_FOC_16Lessons_Simulink/
├── startup_pmsm.m           # MATLAB 一键初始化脚本（添加路径并加载 pmsm_params）
├── .gitignore               # Git 忽略规则（自动忽略 slprj/*.slxc/*.aux/*.log）
├── README.md                # 项目说明文档
├── models/                  # 第 1~15 课全部 15 个 healthy 级白箱 Simulink 模型 (.slx)
├── scripts/                 # 统一参数脚本、拓展对比实验脚本、黑白矢量出图与模型美化脚本 (.m)
├── slides/                  # 17 页极简三色教学汇报 PPT / PDF 与逐字讲稿 (.pptx / .pdf / .md)
└── reports/
    ├── PMSM_FOC_建模分析与汇报答疑总结.md            # 建模边界、扰动、验证方法与高频质询答疑汇总
    ├── PMSM_FOC_进阶原理与硬件落地讨论总结.md        # 进阶扩展、ADC 采样硬件、双闭环机理与 L03–L08 精讲
    ├── PMSM_FOC_控制器与双闭环精讲总结_L09_L12.md    # L09–L12 电流环、转速环与理想双闭环精讲总结
    ├── PMSM_FOC_功率驱动级精讲总结_L13_L14.md        # L13–L14 三相逆变器、SVPWM 调制与马鞍波验证总结
    ├── pdf/                 # 第 1~16 课全部 15 份纯黑白可双面打印正式 PDF 报告
    └── latex/               # 全部 15 份 XeLaTeX 源码 (.tex) 与 figures/ 纯黑白矢量配图
```

## 快速上手（MATLAB / Simulink）

1. 在 MATLAB 中将当前工作目录切换至本项目根目录；
2. 命令行运行：
   ```matlab
   startup_pmsm
   ```
3. 若使用 MATLAB R2023b 等旧版本打开 R2024b 保存的 `.slx` 模型，先执行：
   ```matlab
   set_param(0, 'ErrorIfLoadNewModel', 'off')
   ```
4. 打开或仿真任意课程模型，例如 Level 5 终极纯基础块开关级整机：
   ```matlab
   open_system('L15_Full_Switching_FOC_Level5')
   sim('L15_Full_Switching_FOC_Level5')
   ```
5. 运行第 16 课四大极端工况全角度压力测试：
   ```matlab
   L15_comprehensive_stress_test
   ```

## 五级渐进课程总览

| 阶段 / 等级 | 课次 | 核心模型 | 核心验收成果 |
| :--- | :---: | :--- | :--- |
| **阶段 1（Level 1）** | L01–L03 | `L01`–`L03` | 顶层 FOC 架构、`M01` 机械转轴模型、旋转磁场与转矩 |
| **阶段 2（Level 2–3）** | L04–L08 | `L04`–`L08` | Clarke/Park 坐标变换、`M02` 电磁耦合与反电势、完整三相白箱本体 |
| **阶段 3（Level 4）** | L09–L12 | `L09`–`L12` | 带宽法电流环 + 前馈解耦、典 II 型抗饱和转速环、Level 4 零误差双闭环 |
| **阶段 4（Level 5）** | L13–L16 | `L13`–`L15` | 100% 纯基础块 `M08` 逆变器、`M07` SVPWM 马鞍波、Level 5 终极开关级整机与四大压力测试 |

## Git 版本管理说明

- 本项目已启用本地 Git 仓库（`main` 分支），所有仿真缓存（`slprj/`、`*.slxc`）与 LaTeX 临时文件（`*.aux`、`*.log`）均已通过 `.gitignore` 自动过滤；
- 日常修改模型或参数后，可使用标准命令提交快照：
  ```bash
  git status
  git add -A
  git commit -m "描述本次修改内容"
  ```
