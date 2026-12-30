# 19 · Sprint 2 验证记录

MATLAB R2024b Update 10（24.2.0.3361896），Windows，隔离启动目录。20 项通过，0 失败，0 未完成。对扩展全部 11 个 .m 文件运行 checkcode，最终无报告。仅使用合成数据和 Sprint 1 注入的模拟 Interface。

```matlab
% 从 VizSeek 根目录运行
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
r = runtests(fullfile(root,'tests'));
disp(table(r))
assertSuccess(r)
```

|测试文件|通过|覆盖范围|
|---|---:|---|
|[testInfrastructure](../extensions/data_workbench/tests/testInfrastructure.m)|10|原样运行。四种格式、空值、隔离、模拟接口、工作区保护、回调及失败历史|
|[testOperators](../extensions/data_workbench/tests/testOperators.m)|10|Select 三模式、嵌套条件、六类比较、数学域、分类映射、事件边界、空表、失败原子性、链路和二次筛空|

## 手工核对 testPipeline

按 [Select](16_select_operator.md) 和 [Mutate](18_mutate_operator.md) 的顺序执行。原始 SubjectID 为 [1 1 2 2]，TrialID 为 [1 2 1 2]。前三行起点相同。

|步骤|手算结果|原始行|
|---|---|---|
|Select|按 Code、OnsetSec、OffsetSec 排列为 [1 0 .25; 2 0 .5; 2 0 1; 3 1 1.25]|1、2、3、4|
|Mutate duration|新增秒数 [.25 .5 1 .25]|1、2、3、4|
|Filter ge .5|保留 [2 0 .5 .5; 2 0 1 1]|2、3|
|Mutate multiply|新增毫秒数 [500 1000]|2、3|
|再执行 Filter gt .5|保留原始行 3，拒绝原始行 2|3|

测试逐步比较完整矩阵，并核对来源、父 ID、Subject、Trial、历史和原始快照。testEmptyAfterFiltering 验证逐行 ID 在缩至单行后继续筛空，标量 TrialID 仍保留。

## 基础设施变更与限制

唯一改动的 Sprint 1 文件是 [OperationEngine.m](../extensions/data_workbench/+vizseekwb/OperationEngine.m)。execute 为 Select、Filter、Mutate 增加固定分派，要求单输入且省略第六个业务参数 handler，防止覆盖内置实现。其他名称沿用受信任的旧回调接口。参数不解释为代码。执行前解析输入并检查输出名，验证结果、诊断及父 ID 后才登记。失败会写入 History 的 failed 记录并重新抛出错误。testFailures 覆盖重复名称、无效列、非法条件及类型错误，确认没有半成品。成功时 r.OutputID 对应条目 ID，r.Request 保存模式、参数与父引用。

[runOperator](../extensions/data_workbench/+vizseekwb/private/runOperator.m) 复用原有 DataAdapter 和 VariableWorkspace。首次处理原始输入时生成工作区内唯一的 (SourceID, RowIDs) 引用，行号从 1 开始。后续直接继承或筛选映射。原始元数据需留出 Workbench 字段。原始多行等长 SubjectID、TrialID 向量记入 RowFields 并同步筛选，单值视为固定元数据。任意其他元数据按源级保留，无自动行对齐。原始试次窗口和时间坐标不变。

映射只在本工作区有效，手工派生表的来源真实性依赖调用方，缺少映射时拒绝推测。尚不支持多源关系、任意 MATLAB 对象列、自动单位检查和跨会话追踪。拒绝行清单与历史占用内存，大数据规模未测。未连接实验室、运行现有 UI 或验证视频同步。未更改核心、播放器、multi-lib 或数据目录。
