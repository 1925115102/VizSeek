# 31 · Sprint 5 验证与历史工作流 D

Windows，MATLAB R2024b Update 10，隔离启动。最终运行 58 项通过，0 失败，0 未完成。19 个扩展和测试 .m 文件运行 checkcode 无报告。仅用合成数据和既有模拟接口，无新增工具箱。

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
r = runtests(fullfile(root,'tests'));
disp(table(r))
assertSuccess(r)
```

|套件|通过|覆盖|
|---|---:|---|
|testInfrastructure|10|原始变量保护、工作区、回调及失败记录|
|testOperators|10|Select、Filter、Mutate|
|testGroups|11|分组、统计、贡献行及多次汇总|
|testSlice|13|时间与试次边界、窗口与复用|
|[testSequence](../extensions/data_workbench/tests/testSequence.m)|14|历史三路径、前后引用、全部时间差、分类转移、连续段、分区、重叠窗口、普通表、采样、空表、单例、错误原子性、单段及分组排除、身份冲突、转移概率|

首轮发现单一分区时 repelem 返回行向量，导致位置计算维度不一致。改为直接按编号索引，复跑全部测试并补充单段及异常分区验证。

## 历史 D

依据 [09](09_research_workflow_patterns.md) 和 [12 第 3 节](12_workflow_reconstruction_examples.md)。testHistorical 使用 [28](28_sequence_operator.md) 的合成四行事件，类别 1 为 A，2 为 B。同一主体的试次 1 为 A[0,1]、B[1.5,2]、A[3,4]，试次 2 只有 A[10,11]。先选择 OnsetSec、OffsetSec、Code，隐藏的 SubjectID 和 TrialID 由 Context 保留。

|路径|顺序及问题|手工与实测|
|---|---|---|
|A|Select → Sequence pair → Mutate subtract → Aggregate mean。所有相邻事件之间间隔多长？|1.5−1=0.5，3−2=1 秒，平均 0.75 秒|
|B|Select → Filter A → Sequence pair → Mutate subtract → Aggregate mean。允许中间有其他类别时，下一次 A 何时出现？|3−1=2 秒，均值 2 秒|
|C|Select → Sequence pair → Filter 当前 A 且下一项 A。原序列中是否有直接 A→A？|仅 A→B 和 B→A，筛后零行|

B 在配对前移除了 B 类事件。C 保留原相邻关系再判断两端，不能跨过中间的 B。第二试次为单例，三个路径均未产生跨试次的 6 秒差。测试同时核对原始矩阵与汇总后的角色映射。

## Slice → Sequence

testWindow 使用两个命名起点 0、1 秒，各向后 3 秒。源事件为 [1,1.5]、[2,2.5]、[3,3.5]。按半开窗口，第一个窗口含原始行 1、2，第二个窗口含 1、2、3。故两窗分别产生 1 对和 2 对。显式 Select 移除 WindowID 后再配对，仍正确恢复边界。

|窗口|当前源行 → 后继源行|
|---|---|
|1|1 → 2|
|2|1 → 2，2 → 3|

逐对断言两端 Slice 命中的窗口相同。下游 Group、Aggregate 得到计数 [1,2]，原窗口登记 Selected 仍为 [2,3]。testTransitionProbability 另以类别 [1,2,1,2,1,1] 验证从 1 出发共三次，其中到 2 为 2/3、自转移为 1/3。

## 文件与范围

修改前备份整个扩展。与备份逐文件对比，旧文件仅三处变化。

- OperationEngine.m 注册单输入 Sequence，并将身份阻断写入失败诊断。
- private/runOperator.m 分派 Sequence，保留普通表 WindowID，更新 Filter 的关系索引及 Group，防止序列结果被误用为 Slice 事件。
- private/summarizeRows.m 沿用成员顺序保存关系索引，兼容多次汇总。

新增 private/sequenceOrder.m、private/sequenceRows.m、tests/testSequence.m。未改 DataAdapter、VariableWorkspace、旧测试、multi-lib、UI、加载和同步逻辑。未启动原应用或读取参与者数据。未验证大数据性能及真实实验协议。多层序列和 Match 尚不支持。

|文件|修改前后相同的 SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|
