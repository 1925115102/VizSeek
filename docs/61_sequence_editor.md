# 61 · Sequence

[sequenceOrder](../extensions/data_workbench/+vizseekwb/private/sequenceOrder.m) 在排序索引上工作，保留父表。SubjectID、TrialID、WindowID 的可见列和隐藏身份按引擎规则核对。Partition 追加分区字段，已有 Group 键仍参与。SingleScope 用于明确确认缺失身份的单一范围，不放宽已知冲突。

Order 允许 input、onset、offset、timestamp、columns。columns 按 OrderBy 多行先后排序，缺失排序值排后，同值以原输入位置打破并列。普通表做时间排序、gap 或带 MaxGap 的 run 时要指定 TimeFields 和秒。顺序定义会改变邻居，尤其应区分先 Filter 和后 Filter。

|模式|配置与含义|
|---|---|
|previous、next|Columns 与 Names 逐行配对，Offset 为正整数位置差，边界缺少邻居时保留缺失|
|pair|相邻当前行与下一行的指定列，不能用 Offset 跳行|
|gap|Difference 为当前字段和下一字段，计算下一值减当前值，Name 指定结果列。负值和零保留|
|transition|Category 指定类别，Missing 选 include、break、error，ExcludeSelf 可去自转移|
|run|同样选择类别和缺失策略。可指定非负 MaxGap 秒，RunLength 是记录数，非持续时间|

[sequenceRows](../extensions/data_workbench/+vizseekwb/private/sequenceRows.m) 保存 Current、Related 和 InputSourceRows。Analysis → Sequence links 显示分区、位置、当前与关联的父行和原始行。previous 的 Related 指向前项，其他模式遵循引擎向后关联。run 另有首尾和长度，transition 显示 From 和 To。上方概览显示分区数、边界缺失、并列、缺失排序值及负、零间隔计数。实际数值列可在 Table 查看。

![隐藏身份仍限制邻接关系](ui73c/sequence.png)

Behavior 夹具中，首试次是 A、B、A，第二试次只有 A。去掉可见 SubjectID、TrialID 后原间隔仍为 0.5 和 1 秒。先筛 A 再求间隔得到 2 秒。先构造 transition 再筛 A→A 为 0 行。这个差异来自邻居集合的变化。
