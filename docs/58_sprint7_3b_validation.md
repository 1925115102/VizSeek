# 58 · Sprint 7.3B 验证记录

Windows MATLAB R2024b Update 10，原生 MATLAB UI，隔离启动，仅合成数据。修改前完整备份并逐文件核对扩展。[基线日志](ui73b/baseline.log) 包含 [93 项原测试](ui73b/baseline.csv) 及 verifyWorkbenchShell、verifyReversibleWorkspace、verifyEditors。均通过。

## 最终结果

- [自动化测试 96/96](ui73b/tests.csv)。原 93 项未改。新增 [testSummaryInspection](../extensions/data_workbench/tests/testSummaryInspection.m) 的 3 项测试覆盖 101 组跨页、102 成员贡献追溯和全部排除后的空表。checkcode 无报告。
- [最终 MATLAB 日志](ui73b/validation.log) 单独记录四套 UI 验证。旧三套重跑通过，含 34 模式导航、空与百万行预览、17 个已有交互模式。新增 [verifySummaries](../extensions/data_workbench/verification/verifySummaries.m) 用窗口原生控件与回调执行。16 种方法在同一有序请求中与独立 OperationEngine 的整张结果表 isequaln 对比，并修订重跑。方法清单见 [56](56_aggregate_editor.md)。
- 工作流 A 选用 ChildEye 全部五个相关列，类别字段为 Code。计算 Duration，保留 ≥0.5 秒的 12 条事件，按 SubjectID、TrialID、Code 得到 3 组，大小为 6、3、3。countRows、sum、mean、countValid 与独立引擎结果一致。检查贡献数和原始行，撤销后修订 mean 为 median，两个分支均可访问。另测连续撤销和重做、取消分组、丢弃普通键或身份键、筛选重分组、Mutate 保持分组、原表不变。
- 工作流 B 分别验证 0.25 与 0.50，两个结果同时保留。另测缺失键三策略、失败保留 Redo、无效权重、全缺失、零分母、空输入、表达式复制与删除。见 [57](57_statistical_transparency_and_analysis_units.md)。
- exportapp 截图复核发现 R2024b 切换不同列结构时旧表头可能残留。Analysis 现在仅在结构变化时重建检查表，重新导出确认诊断表头。控件验证不是物理键鼠测试。未测真实参与者数据、跨设备 DPI、百万组汇总或所有方法参数组合。

## 注册表覆盖

|ID|操作|全部注册模式|可交互执行|UI 验证|
|---|---|---|---|---|
|01|Select|include、exclude、reorder|3/3|7.3A 复测通过|
|02|Filter|where|1/1|7.3A 复测通过|
|03|Slice|absolute、trial、event、relative|0/4|只验证导航|
|04|Match|key、category、temporal、registry|0/4|只验证导航|
|05|Group|by、ungroup|2/2|7.3B 通过|
|06|Mutate|add、subtract、multiply、divide、ratio、duration、abs、log、sqrt、constant、ifelse、map、bin|13/13|7.3A 复测通过|
|07|Aggregate|summary|1/1|7.3B 通过|
|08|Sequence|previous、next、pair、gap、transition、run|0/6|只验证导航|
|合计|||20/34|其余 14 个仅预览|

## 文件审计

以下路径相对 extensions/data_workbench。唯一修改的既有文件为 launchDataWorkbench.m，增加两个算子入口、恢复与描述性预览、Analysis 分页、动态表头和 units 合成会话。新增 +vizseekwb/summaryEditor.m 管理参数与序列化，+vizseekwb/analysisPage.m 读取元数据页，+vizseekwb/statPolicy.m 复用固定策略说明。新增 tests/testSummaryInspection.m 和 verification/verifySummaries.m 承担单元与 UI 验证。其余扩展文件与备份一致。未修改引擎、注册表、AnalysisSession、VariableWorkspace、multi-lib、原 UI、播放或同步。主程序及播放器前后 SHA-256 相同。

|文件|SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

## 本地复核

```matlab
base = fullfile(pwd,'extensions','data_workbench');
addpath(base,fullfile(base,'verification'));
assertSuccess(runtests(fullfile(base,'tests')));
folder = tempname;
mkdir(folder);
verifyWorkbenchShell(fullfile(folder,'shell'));
verifyReversibleWorkspace(fullfile(folder,'session'));
verifyEditors(folder);
verifySummaries(folder);
```

本阶段止于 7.3B。
