# 69 · Sprint 7.4 验证与文件审计

Windows MATLAB R2024b Update 10，隔离启动，原生控件，仅合成数据。修改前已备份整个扩展并逐个文件核对。复核文档 37–64 与实际引擎历史后，复用了既有 Analysis、Diagnostics、Provenance、describeError、分析索引和导航机制。

## 验证分层

|层级|实测结果|
|---|---|
|修改前|[99 项明细](ui74/baseline.csv)、[四套窗口验证](ui74/base.log)、[时间与关系验证](ui74/baseTime.log) 通过|
|自动化|[106 项明细](ui74/tests.csv)，原有 99 项和新增 [7 项](../extensions/data_workbench/tests/testInspection.m) 全部通过。覆盖分页与筛选、撤销分支和删除重名、错误、审计、隐藏身份、未知覆盖、百万行|
|原有窗口回归|[regression.log](ui74/regression.log) 包含 verifySummaries、verifyWorkbenchShell、verifyReversibleWorkspace 和 verifyEditors。[temporal.log](ui74/temporal.log) 包含 verifyTemporal 全部原有流程及扩展 D。8 个算子、34 个模式均保留|
|新增检查|[final.log](ui74/final.log) 含最终 checkcode、106 项与 [verifyInspection](../extensions/data_workbench/verification/verifyInspection.m)。[auditTime.log](ui74/auditTime.log) 为时间检查增量复测|
|人工复核|查看 exportapp 窗口截图，检查列名、错误区和紧凑布局。未进行物理键盘或鼠标走查、真实参与者数据、跨屏 DPI 或超长会话验证|

最终 Code Analyzer 未输出建议。初次检查发现历史按钮捕获了旧的步骤号，已改为操作时读取当前游标。紧凑截图发现部分缺失身份使摘要显示为整项缺失，已分开显示类型、维度和实际缺失行数。修正后重跑相关检查。部分早期回归日志包含验证脚本变量名提示，最终代码已将该循环变量独立命名。

## 五个场景

- A 从 ChildEye 依次 Select、Mutate、Filter、Group、Aggregate，逐步查看参数与诊断。检查拒绝的 6 行、贡献来源和审计入口。只读导航前后当前输入和命令预览一致。
- B Match 限制为 1 导致失败。查看标识符、技术信息和原参数，确认 Redo 仍可用。手动修正为 50，成功与失败并存。
- C 分别创建 ≥0.5 和 ≥0.3 的 Filter 分支。历史中检查两支，沿旧输出回查原操作，Revise 恢复 0.5 和原输入。
- D 复现命名响应 0.4 秒和 50% 比例。核对未命中锚点与右来源。窗口补全保留 [2,1.5,NaN]，仅已知完整覆盖时显式置零。未知分支仍显示 unknownCoverage。验证跨页历史。
- E audit 入口有 7 条合成事件，包含重复可见行、重复时间、负时长、零时长、缺失时间、缺失身份与重叠；自动化逐项断言。核对原始数据未改且无 Undo 步骤。

![未知覆盖](ui74/unknownAudit.png)

## 性能口径

一百万行两列 double 合成连续数据，两个数值列各有一百万个不同值。最终单元测试独立测得 0.182 秒，UI 回调内的实际审计计算 0.128 秒。均为单次观测，无抽样，不含窗口启动、生成数据、前端绘制和翻页。未测峰值内存、宽表、高基数字符串或多次统计分布。不可外推到一般实验数据。

![百万行结果](ui74/million.png)

## 修改清单

相对 extensions/data_workbench，既有文件共修改四个。

|文件|原因|
|---|---|
|launchDataWorkbench.m|挂接两个页面、显式检查与修订入口、成功和失败计时、audit 合成会话|
|+vizseekwb/AnalysisSession.m|recent 新增可选 ids 参数，复用当前状态判定，只生成指定历史页的状态，保留原两参数调用方式|
|+vizseekwb/temporalEditor.m|两处 numel(parts)==1 改用 isscalar(parts)。parts 是 strsplit 返回的 cell 向量，两种判断等价|
|verification/verifyTemporal.m|新增可选 D 检查，直接复用 A、C 已生成的窗口和关系记录，默认原有场景保留|

新增 +vizseekwb/inspectionUI.m、historyPage.m、operationDetail.m、parameterText.m、diagnosticPage.m、auditVariable.m，分别承担只读 UI、历史分页、引用检查、类型化参数展示、逐行引用和显式审计。新增 tests/testInspection.m、verification/verifyInspection.m。未更改 OperationEngine、VariableWorkspace、注册表、算子、multi-lib、原 UI、播放与同步。

|原始文件|前后相同的 SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

## 复核命令

```matlab
base = fullfile(pwd,'extensions','data_workbench');
addpath(base,fullfile(base,'verification'));
assertSuccess(runtests(fullfile(base,'tests')));
folder = tempname;
mkdir(folder);
verifySummaries(fullfile(folder,'summary'));
verifyWorkbenchShell(fullfile(folder,'shell'));
verifyReversibleWorkspace(fullfile(folder,'session'));
verifyEditors(folder);
verifyTemporal(fullfile(folder,'time'),'MABCD');
verifyInspection(folder);
```

本轮止于 7.4。
