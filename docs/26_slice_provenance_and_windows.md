# 26 · 窗口登记与一对多来源

[实现](../extensions/data_workbench/+vizseekwb/private/sliceRows.m) 按请求顺序分配从 1 开始的 WindowID。窗口内沿用源行顺序，重叠命中逐次输出。ID 仅在这次切片内唯一。登记表为列式 struct，存放在 e.Variable.Metadata.Workbench.Slice.Registry 和报告 r.Diagnostics.Handler.Registry。

|字段|含义|
|---|---|
|WindowID、SubjectID、TrialID、TrialRows|窗口及可靠身份。未知字段可为 []。TrialRows 与 TrialID 分离|
|AnchorID、AnchorName、AnchorSourceID、AnchorRows、AnchorTimes|锚点工作区快照、原始变量 ID、源行及绝对边界。无锚点时为空|
|Requested、Effective、RequestedDuration、EffectiveDuration|原请求与试次裁剪后的边界及秒数|
|Valid、TrialClipped、Overlapping|窗口有效性、试次裁剪及同一身份内正长度重叠|
|Selected、Empty、MissingSource、Status|命中行数、有效且无命中、缺源标志和状态|
|Coverage、CoverageKnown、CoveredSeconds、CoverageConflict|外部指定的观察范围、是否已知、窗口交集秒数、完全在范围外却有命中|
|SubjectConflicts、TrialConflicts|时间条件成立后按主体及试次依次排除的候选行数|

Coverage 每窗一行，可用 [NaN NaN] 标记未知。仅接受正时长的已知区间。局部覆盖可由 CoveredSeconds 与 EffectiveDuration 比较。状态优先级为 invalid、missingSource、unknownCoverage、outsideCoverage、empty、selected。Empty 表示有效窗无命中，须结合状态理解。未知覆盖仍可命中事件。空来源默认代表已提供的零行快照；若已知数据缺失，可登记带 Metadata.SourceMissing=true 的对应类型空快照。未登记的名称仍触发 VizSeek:Missing，防止把拼写错误解释为缺失数据。标记缺源的非空快照或缺失锚点来源会被拒绝。

## 追溯与下游算子

```matlab
L = e.Variable.Metadata.Workbench;
S = L.Slice;
i = L.SliceIndex(1);                 % 第一个未汇总输出行
window = S.WindowID(i);
sourceRow = S.SourceRows(i);         % 对应 L.SourceID 原始行
before = S.OriginalTimes(i,:);
clipped = S.Clipped(i);
R = S.Registry;
if ~isempty(R.AnchorID)
    anchorRow = R.AnchorRows(window);
end
```

S.Origin 记录相对计算使用的原点。S 是 Slice 时的固定快照。SliceIndex 引用具体命中，区别同一源行的多次使用。Select 可移除分析列，保留独立映射。Filter 同步筛选 SliceIndex，并在拒绝诊断中保存相应索引。Registry.Selected 始终描述最初切片。Mutate 保持索引，Group 在切片后按实际行重建分组。请保留 WindowID 分析列，按窗口分组时显式指定该键，避免跨窗口混合。

[Aggregate](../extensions/data_workbench/+vizseekwb/private/summarizeRows.m) 将 SliceIndex 改为每个汇总行一个 cell，顺序与 RowIDs 一致，重复源行不去重。以 L.SliceIndex{j} 查该组全部命中。首次汇总时可再应用 Members{j}.Contributes.(统计列名) 的掩码，参见 [22](22_aggregation_provenance.md)。没有命中的窗口仍在 Registry，Group 不生成空组。

报告的 Handler 另含 InputRows、OutputRows、RequestedWindows、ValidWindows、InvalidWindows、EmptyWindows、ClippedEvents、ReusedSourceRows、OverlappingWindows、MissingTemporalRows、InvalidIntervals 和两类冲突总数。重用数统计被多次命中的不同源行，重叠数统计参与重叠的窗口个数。逐窗扫描源行并检查其他窗口，时间开销随窗口数和行数增长，尚未做大规模基准测试。
