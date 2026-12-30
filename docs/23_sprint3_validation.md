# 23 · Sprint 3 验证记录

MATLAB R2024b Update 10，Windows，隔离启动。使用合成矩阵、普通表及原有模拟 Interface，无参与者数据。最终运行 31 项通过，0 失败，0 未完成。14 个扩展及测试 .m 文件的 checkcode 无报告。which quantile 指向 MATLAB 自带 toolbox/matlab/datafun/quantile.m。未引入额外工具箱或服务。

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
r = runtests(fullfile(root,'tests'));
disp(table(r))
assertSuccess(r)
```

|套件|通过|主要检查|
|---|---:|---|
|[testInfrastructure](../extensions/data_workbench/tests/testInfrastructure.m)|10|原始保护、快照、接口模拟、工作区、旧回调|
|[testOperators](../extensions/data_workbench/tests/testOperators.m)|10|Select、Filter、Mutate、行级来源与失败历史|
|[testGroups](../extensions/data_workbench/tests/testGroups.m)|11|键类型、缺失三策略、取消分组、键变动、统计方法、权重、空组、原子性、行为链路、二次聚合、全部排除|

首轮发现 ungroup 的空字段校验失败。改为检查 fieldnames 为空，并加入二次聚合与全部排除用例后完整复跑通过。

## 行为分析核对

[20](20_group_operator.md) 和 [21](21_aggregate_operator.md) 可连续运行。testBehavior 使用同样数据。事件均从 0 开始，D 为 [1,.25,3,2,4,.5] 秒。保留 D≥.5 后，第 2 行被剔除。按 SubjectID、TrialID、Code（Object）首次出现顺序分组。

|Subject / Trial / Object|原始行|事件数|合计秒|平均秒|中位秒|样本 SD|有效数|
|---|---|---:|---:|---:|---:|---:|---:|
|2 / 1 / 2|1、3|2|4|2|2|√2|2|
|2 / 2 / 1|4、5|2|6|3|3|√2|2|
|1 / 1 / 2|6|1|0.5|0.5|0.5|NaN|1|

逐项断言整张结果表、原始行列表、来源 ID、原始数据与元数据。testStats 另用 [1,2,3,4,NaN] 核对样本方差 5/3、总体方差 1.25、Q25 为 1.5、IQR 为 2、MAD 为 1。testWeights 核对正权重、缺失、负权重、零分母及两类显式比例分母。testFailure 验证缺参数、重名及无效键均记录失败且未登记部分输出。

## 修改范围

修改前完整备份 extensions/data_workbench。逐文件比对确认仅改动三个旧文件。

- DataAdapter.m 的 checkValue 允许 MATLAB categorical 值通过快照验证，用于分类键和计数。
- OperationEngine.m 为 Group 和 Aggregate 注册内置单输入分派，保留其他名称的可信回调路径。
- private/runOperator.m 负责分组生命周期与聚合调用，并让 Filter 正确处理 cell 型汇总行映射和成员记录。
- 新增 private/partitionRows.m、private/summarizeRows.m 及 tests/testGroups.m。VariableWorkspace 与旧测试未改动。

修改前后 SHA-256 相同。

|文件|SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

未修改 multi-lib、加载、同步或 UI。未运行原应用、实验室数据读取或大规模性能测试。单来源与二次聚合限制见 [22](22_aggregation_provenance.md)。
