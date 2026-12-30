# 36 · Sprint 6 验证与 Core Engine Review

Windows，MATLAB R2024b Update 10，隔离启动目录。最终 77 项通过，0 失败，0 未完成。扩展内 26 个 .m 文件运行 checkcode 无报告。没有新增工具箱。只使用合成数据及旧测试的模拟接口。

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
files = dir(fullfile(root,'**','*.m'));
for k = 1:numel(files)
    checkcode(fullfile(files(k).folder,files(k).name))
end
r = runtests(fullfile(root,'tests'));
disp(table(r))
assertSuccess(r)
```

|套件|通过|
|---|---:|
|testInfrastructure|10|
|testOperators|10|
|testGroups|11|
|testSlice|13|
|testSequence|14|
|[testMatch](../extensions/data_workbench/tests/testMatch.m)|19|

新增测试覆盖六种连接、异名复合键、重复及缺失键、基数、重命名和冲突、类别关系表、十种时间关系、边界接触、点采样、选择与并列、独占、空表、作用域、无效时间、候选及输出上限、失败原子性和双侧来源。下列四个工作流的可执行版本均在 testMatch 中。历史依据见 [09](09_research_workflow_patterns.md) 与 [12](12_workflow_reconstruction_examples.md)。

## A · 命名后首次注视，testNamingH

同一受试者同一试次 [0,12)，三个同对象命名起点为 2、6、10。Sequence next 获取下一起点。Mutate subtract 显式减 0.1 秒，最后一项用 Mutate ifelse 指定试次终点 12。三个分析窗为 [2,5.9)、[6,9.9)、[10,12)。0.1 仅是该历史例的选择，算子中没有这一常量或浮点容差。

|命名|同对象注视|验证结果|
|---|---|---|
|2|[1,3)|coversOnset 命中，Already Looking，排除出响应分母|
|6|[6.4,7)、[8,9)|startsWithin 有两个候选，first 按 OnsetSec 选择 6.4，lag 为 0.4 秒|
|10|无|完整覆盖下没有合格事件，保留锚点，后继时间为 NaN|

显式声明 Coverage=true，且合成协议把完整观察下未命中计为未响应。一秒内响应比例为 1/2。该口径不可外推到覆盖未知的真实记录。单元测试的数值断言容差仅用于验证十进制运算。

## B · 跨变量表型与词汇评估，testVocabularyK

行为表主体顺序为 [3,1,2]，评估表为 [1,1,3,5]。以 SubjectID 对 Who 执行 full，TrialID 不作为约束。1、3 命中，2 仅行为表有记录，5 仅评估表有记录。右侧主体 1 重复一次，oneToOne 配 report 标记违规并保留两条。结果词汇列为 [55,11,NaN,NaN,65]。原始缺失和没有匹配都保留 NaN，可用 MatchStatus 和双侧行号区分。断言左行 [1,2,2,3,NaN]、右行 [3,1,2,NaN,4]。

## C · 补全窗口，testRegistryF、testMissingRegistry、testDerivedAnchor

重建 [Sprint 4](27_sprint4_validation.md) 的三次命名。Slice 结果按窗口聚合，registry 左连接 stats。

|WindowID|原命中|合计秒|明确的局部分析赋值|
|---|---:|---:|---:|
|1|2|2|2|
|2|1|1.5|1.5|
|3|0|NaN|完整覆盖且零命中时为 0|

第三窗覆盖改为未知后仍为缺失。另测 SourceMissing=true 的空快照保留 missingSource。左右登记内容不同的 WindowID 连接会失败。同一切片的重叠窗口复用事件时，时间匹配两侧的 WindowID 逐对相等。派生锚点保留直接名称和原始行引用。

## D · 双角色共同注意候选，testJoint

儿童和家长以不同变量表示，使用相同 SubjectID=9、TrialID=2。要求同对象且正时长重叠。匹配交集为 [1,3)、[2,3)、[4,4.1)。Filter 保留至少 0.5 秒的前两项，Mutate 转为毫秒，按主体 Group 再 Aggregate 得 2 对、3000 毫秒。两项区间并集仅 2 秒。求和不能当作唯一覆盖时长。此为合成操作定义，未经实验室认定。

## 修改审计与限制

修改前完整备份扩展。逐文件比较，旧文件只有以下三项变化。

- OperationEngine.m 注册双输入 Match 和单输入 registry，将 MATLAB 关系表验证并规范为值类型参数，复用原有错误历史和父 ID 验证。
- private/runOperator.m 让 Filter 裁剪 MatchIndex，并记录拒绝的关系引用。
- private/summarizeRows.m 在多对一汇总及再次汇总中保留关系索引。
- 新增 private/matchRows.m、matchCandidates.m、matchColumn.m、matchConditions.m、matchSelect.m、windowTable.m 及 tests/testMatch.m。DataAdapter、VariableWorkspace 和旧测试不变。

|文件|修改前后 SHA-256 相同|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

未更改 multi-lib、数据加载、视频或同步逻辑，也未启动原应用进行交互验证。未读取参与者数据。审查重点包括覆盖声明的科学依据、不同类别域的映射、独占排序的敏感性、单桶规模和来源链的内存开销。未做大规模性能基准或全局最优分配。开发停在 Core Engine Review，未开始 UI、推断统计或研究模板。
