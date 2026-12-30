# 30 · 有序关系与来源

[sequenceRows.m](../extensions/data_workbench/+vizseekwb/private/sequenceRows.m) 为每次操作建立只读关系快照。以下示例接续 [28](28_sequence_operator.md) 中的 pairs。

```matlab
L = w.get('pairs').Variable.Metadata.Workbench;
S = L.Sequence;
idx = L.SequenceIndex(1);
a = S.Current(idx); b = S.Related(idx);
assert(S.ParentID == w.get('src').ID)
source = w.get(L.SourceName);
assert(source.ID == L.SourceID)
current = source.Variable.Raw(S.InputSourceRows(a),:);
if ~isnan(b)
    neighbor = source.Variable.Raw(S.InputSourceRows(b),:);
end
```

|字段|语义|
|---|---|
|L.SourceID、SourceName、SourceType|工作区内原始变量身份及类型|
|L.RowIDs|当前角色的原始行号，汇总后为成员列表。完整两侧引用须查 Sequence|
|S.ParentID、InputSourceRows|直接输入快照 ID 及其每行的原始行号|
|S.Mode、Parameters、Keys|模式、排序与缺失政策、实际分区键|
|S.Partition、Position|按输入行索引的分区编号及排序后位置|
|S.Current、Related|按关系索引的两个输入行号。previous 指前项，next 指后项，配对类指下一项，run 指同一分区下一行，可能已属于下一段。无引用为 NaN|
|S.First、Last|run 专用，输入行号。通过 InputSourceRows 取得首末原始引用|
|S.InputSliceIndex|切片输入每行对应的命中索引。可从 L.Slice.WindowID 和 Registry 查回窗口、锚点、裁剪与原始时间|
|L.SequenceIndex|当前结果行到关系快照的索引。汇总后为 cell|

相邻两对可分别将同一行用作下一项和当前项。重叠窗口内相同源行也可出现多次。应同时保留 ParentID、输入行引用和 SliceIndex。不能用时间戳或源行号单独识别某次窗口命中。

## 操作后的行为

- Select、Mutate、Group 保留快照和关系索引。Filter 只裁剪现有关系并保存拒绝行的 SequenceIndex，不会在剩余事件之间重新接边。若要重新定义相邻性，应先筛原变量。
- [summarizeRows.m](../extensions/data_workbench/+vizseekwb/private/summarizeRows.m) 按组拼接 SequenceIndex，沿用 [22](22_aggregation_provenance.md) 的成员和统计量贡献掩码。首次聚合时可用 L.SequenceIndex{j}(L.Members{j}.Contributes.Avg) 取得 Avg 的贡献关系。再次聚合时先按 SourceLengths 还原父行边界。
- 切片的当前角色仍可按 [26](26_slice_provenance_and_windows.md) 追溯。另一角色的 WindowID 取 L.Slice.WindowID(S.InputSliceIndex(b))。两者必须相同。
- Sequence 仅处理未聚合且尚未生成序列的输入。请先 Slice 再 Sequence。配对结果不能充当新一轮 Slice 的锚点或源。多层关系嵌套、跨工作区 ID 和跨变量 Match 均不在本轮范围。
