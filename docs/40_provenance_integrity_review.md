# 40 · 来源、统计与时间完整性

## 贯穿八算子的验证

[testAuditRoles](../extensions/data_workbench/tests/testCoreReview.m) 以三个事件 [1,2,1]、[1,3,2]、[2,4,3] 和独立评估表为输入，两个事件起点相同。窗口 [0,4)、[1,3) 重复使用这些事件。

```mermaid
flowchart LR
 A[事件] --> B[Slice] --> C[Select 隐藏身份和窗口] --> D[Sequence pair]
 D --> E[Match]
 F[评分 0 / NaN / 4] --> E
 E --> G[Filter] --> H[Mutate] --> I[Group WindowID] --> J[Aggregate mean]
```

每窗都产生 1→2、2→3 两对。当前角色按 Code 连接评分后乘二。两个组结果均为真零。各组两个成员中仅第一项参与均值，Contributes.Avg 均为 [true;false]。检查 MatchIndex 为 {[1;2];[3;4]}，评分原始行 [1;2;1;2]，从左侧 SequenceIndex 回取两个原始角色及窗口。删除仍被引用的 link 条目抛出 VizSeek:Dependent。

|层次|定位方式|审查要点|
|---|---|---|
|原始与投影|工作区 ID、Workbench.SourceID、RowIDs、Context|主体、试次和窗口列可隐藏。不可用重复时间、当前行号或名称重建原始身份|
|Slice|SliceIndex → Slice.WindowID → Registry|原始行可多次出现。Filter 不改注册时 Selected。空窗不制造行|
|Sequence|SequenceIndex → Current、Related → InputSourceRows、InputSliceIndex|RowIDs 只对应当前角色；前后项可能缺失或复用|
|Match|MatchIndex → LeftRows、RightRows → 各侧 SourceRows|按 InputID 取父快照，semi 看 RightSets。未匹配侧不可替换为零号行|
|Aggregate|Members.ParentRows 和每列 Contributes|RowIDs 为组成员集合。嵌套分组须沿 ParentID、SourceLengths 和角色映射逐层展开|

这里的 ID 仅在同一个工作区内成立。对多次聚合、空侧、semi 及嵌套匹配，不保证扁平化 RowIDs 与每个角色元素一一对应。审计应始终从直接父行和角色映射出发。原始手工登记的派生表若无经过验证的映射，不应据行数相同断定来源。

## 容易误读的成功结果

|观察|证据或风险|必须明确的解释|
|---|---|---|
|事件加权和等人加权|testStatisticalUnit 用 [0,0,0,1,NaN]；四条有效观测的比例 0.25，两主体各自比例 0、1 的均值 0.5|声明分析单位和有效分母，不能交换两级平均|
|真零与缺失|countRows 含缺失；全缺失 sum 为 NaN；proportion 的 rows 与 valid 不同|显示有效数、缺失数和分母。未知观察窗不得补零|
|窗口补全|testUnknownCoverage 和 testRegistryF。无观测范围的空窗仍为 unknownCoverage、R_N=NaN|只有完整观察且确证无行为方可在独立结果显式填零|
|重复计时|testJoint 中配对时长合计 3 秒、并集 2 秒。多窗口也可复用事件|事件时长、命中次数与唯一覆盖分开报告|
|边界与时钟|[25](25_temporal_boundary_policies.md) 半开区间；Offset 判断右端含、左端不含。Sequence 保留负差，不自动修复反向区间|先看无效时间诊断。未显式声明单位时列名并不能证明测量单位|
|裁剪后的旧衍生列|Slice clip 修改输出端点，其他列沿用输入|切片前算出的 D 仍为原事件时长。窗内时长须另名重算|
|类别映射与复用|同一编码未必同义。exclusive 按左行贪心，Slice 不同命中为不同右输入记录|核对类别域、并列次序和复用粒度。独占不保证原始事件在所有窗口全局唯一|
|身份边界|隐藏 SubjectID 的键连接已修复；普通连接仍可跨试次。Group 不自动按主体拆分|跨角色、异名或汇总后已丢失的身份必须另有明确键。按需求显式分组|

## 存储重叠

Slice.Registry 同时见于结果和报告；Match 保存每侧的原始引用与角色索引，Sequence 既留当前 RowIDs 又有完整 InputSourceRows；Aggregate 保存源行集合、父行和每列掩码。请求参数也同时见于历史与派生来源。MATLAB 可能共享底层值，不能将逻辑字节数直接相加当作实际占用。保留这些数据有利于本地审计，后续优先评估按需展示、共享不可变注册表和历史保留策略。此次没有压缩、删除或改写旧来源格式。
