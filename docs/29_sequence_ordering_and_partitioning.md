# 29 · 分区与排序

[sequenceOrder.m](../extensions/data_workbench/+vizseekwb/private/sequenceOrder.m) 只对索引排序，不修改输入工作区快照。与 [Group](20_group_operator.md) 共用组合键编码。

## 强制边界

1. 核对 SubjectID、TrialID、WindowID。读取表列、元数据、Select 保留的 Context 及 Slice 的实际窗口引用。可恢复的隐藏身份列重新出现在结果表中。缺失、非有限或相互矛盾的已声明身份会失败，不能由 SingleScope 覆盖。
2. 缺少主体或试次身份时，调用者须以 SingleScope=true 明确确认缺少的维度只有一个范围。已知多个 TrialTimesSec 时不能用这一声明绕过试次隔离。带有 TrialRows 的试次切片可按窗口分隔，不将试次行号解释为类别。未切片数据无须 WindowID。
3. 将可选 Partition 和已有 Group.Keys 追加到强制键集合。例如 p.Partition=["Object","Condition"]。额外键的缺失值形成独立组合。Group.Missing='exclude' 的 ID=0 行不参加序列构造。previous、next、run 仍保留这些行，SequenceID=0、位置及引用缺失。配对类模式不输出这些行。相邻关系在剩余合格行内计算。
4. 组合按合格行在输入中首次出现的次序编号。SequencePosition 是分区内从 1 开始的位置。已有 Group 在结果生成后按实际输出行重建。后续 Aggregate 若需按试次或窗口单独统计，应显式 Group 这些键；Sequence 的分区不会取代分析分组。

## 排序

|Order|规则|
|---|---|
|input|按本次输入快照行序。经过 Slice 后是窗口展开后的顺序|
|onset、offset|事件的起点或终点升序，或声明为区间的表的第一、第二时间列|
|timestamp|采样点时间升序，或声明为单一时间列的表|
|columns|另传 OrderBy，例如 ["Priority","Start"]。依次升序，数值按大小，string 按 MATLAB 排序，categorical 按类别次序|

同一组合内的并列值最终按输入行号升序。每个排序键缺失排在该键末尾，不删除记录。时间未知的行可能参与配对，若研究要求完整时间，应在 Sequence 前明确筛除。重复时间、缺失排序值与完整排序键并列分别计数。排序不依赖科学上未验证的时间偏移。

普通 table 做纯位置或类别分析时可指定 input 或 columns。做时间排序、gap 或带 MaxGap 的 run 时，用 TimeFields 声明一个采样列或按起止顺序声明两个数值列，并设 Units='s'。若表列 VariableUnits 有声明，须为 s、sec、second、seconds 之一。行为变量沿用固定时间列名，不能重定义单位。经过 Select 移除的时间列不能用于相应时间计算。普通列排序不自动赋予字段时间含义。

## 诊断

r.Diagnostics.Handler 含 InputRows、OutputRows、SequenceCount、SequenceSizes、Singletons、ExcludedRecords、ExcludedPairs、MissingPrevious、MissingNext、DuplicateOrdering、DuplicateTimestamps、MissingOrderRows、AmbiguousOrder、MissingTimestamps、UnavailableTimeFields、NegativeGaps、ZeroGaps、OverlappingEvents、MissingCategories、IdentityConflicts。

- MissingPrevious 与 MissingNext 在指定步长下统计无位置引用的输入行，含排除行。ExcludedPairs 只计类别策略去掉的候选对。
- DuplicateOrdering 统计分区内完整排序键重复的多余行，input 模式为 0。DuplicateTimestamps 按声明时间列分别统计有限重复值，MissingTimestamps 统计缺失或非有限时间单元格。AmbiguousOrder 标记排序键并列或缺失。
- OverlappingEvents 统计指定步长下有正长度交集的候选事件对。NegativeGaps、ZeroGaps 仅在 gap 或带 MaxGap 的 run 中计算，并同时提供 MissingGaps。其他模式下默认值 0 不代表已测量。RunCount 仅在 run 中提供。
- 身份错误在首个冲突处停止，失败 History 的 IdentityConflicts=1、StoppedAtFirstConflict=true 表示一次阻断，不能解释成全部冲突行数。
