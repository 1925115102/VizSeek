# 46 · Sprint 7.1 窗口验收

启动方式见 [45](45_data_workbench_ui_architecture.md)。在 Windows MATLAB 24.2.0.3361896 (R2024b) Update 10 的独立进程下运行。下图均由 MATLAB exportapp 从可见的运行窗口直接导出，未使用设计稿或重绘。

## Operations · 1440 × 900

![双输入 Slice relative，左侧工作区与下方演示历史](ui71/operations.png)

## 紧凑布局 · 1050 × 760

![连续信号第二页，右侧 Filter where](ui71/compact.png)

## 来源摘要 · 1300 × 860

![Demo_Counts 的来源与父变量](ui71/provenance.png)

## 演示工作区

|变量|类型或用途|行数|
|---|---|---:|
|Demo_Signal|cont，合成正弦波|240|
|Demo_Labels|cstream，循环类别|240|
|Demo_Intervals|event，三个区间|3|
|Demo_GazeEvents|cevent，默认选中|24|
|Demo_Codebook|table，三种形状标签|3|
|Demo_Durations|Mutate duration|24|
|Demo_Windows|Slice absolute，四个请求窗|24|
|Demo_Grouped|Group by WindowID|24|
|Demo_Counts|Aggregate countRows|3|
|Demo_Registry|Match registry，保留无命中窗口|4|

数据由代码确定性生成。最后一个窗口无命中，未声称覆盖充分或自动填零。历史栏显示五次真实演示初始化操作，独立的 History 顶层页仍为占位。

## 验证范围

[verifyWorkbenchShell.m](../extensions/data_workbench/verification/verifyWorkbenchShell.m) 使用原生图形对象设置控件值并触发相应回调，核对组件状态、表格内容和尺寸。它是可见窗口的单独验证，不计入核心单元测试。没有进行物理鼠标键盘自动化。

|检查|结果|
|---|---|
|独立启动、可见性、Resize 属性|通过|
|五个主标签、四个预览子页、十个演示条目|通过|
|搜索 Signal、选中变量、下一页、末页 40 行、返回上一页|通过|
|八个算子、34 个模式与注册表逐项比较、单/双输入、命令预览|通过|
|调整尺寸后中心表宽度变化，紧凑布局控件和三种运行截图|通过|
|关闭工作台后独立对照 uifigure 仍有效|通过|
|原有 86 个回归测试|86 通过，0 失败，0 未完成|
|两个新增 .m 文件 checkcode|无报告|

运行中修正了命令文本类型、默认自动缩放与尺寸回调冲突，以及无参数模式的空列表遍历。最终验证记录见 [MATLAB 日志](ui71/validation.log)。

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root,fullfile(root,'verification'))
verifyWorkbenchShell(fullfile(tempdir,'VizSeekUI71'))
r = runtests(fullfile(root,'tests'));
assertSuccess(r)
assert(numel(r)==86)
```

## 保护检查与限制

已有扩展在修改前完整备份，原 30 个文件逐一比对保持一致。只新增启动文件、独立验证文件及本轮文档和截图。主程序和播放器前后 SHA-256 相同。

|文件|SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

未启动原 VizSeek，未读取参与者数据。关闭隔离用另一独立窗口验证，未在原播放器运行时实测。未修改 multi-lib、视频、同步或现有 UI。没有进行百万行界面压力测试、不同 DPI 或多屏验证。参数编辑、兼容性预检、用户执行和其他顶层页面不在本轮。建议设计审查先确认三栏比例、双输入位置、表格密度及历史区域高度。停在 Sprint 7.1。
