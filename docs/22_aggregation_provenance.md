# 22 · 多行到一行的来源记录

[实现](../extensions/data_workbench/+vizseekwb/private/summarizeRows.m) 在每次汇总时记录直接父条目 ID 与原始来源。保留工作区内不可覆盖的条目 ID，配合该快照内 1-based 行号定位。工作区名称可复用，时间值可重复，二者均不能单独定位行。

接续 [21](21_aggregate_operator.md) 的结果。

```matlab
L = e.Variable.Metadata.Workbench;
M = L.Members{2};
assert(L.ParentID == h.ID)
parentRows = M.ParentRows;           % [3;4]，属于 h
sourceRows = L.RowIDs{2};            % [4;5]，属于 src
used = sourceRows(M.Contributes.Avg);
source = w.get(L.SourceName);
assert(source.ID == L.SourceID)
rawRows = source.Variable.Raw(used,:);
```

- SourceID、SourceName、SourceType 标识原始来源。输出 Variable.Type 固定为 table。原有元数据置于 Metadata.SourceMetadata，避免将源级 SubjectID 向量误当汇总行标签。分组键值直接见结果表。
- Members 与 RowIDs 均为每个汇总行一个 cell。ParentRows 引用本次汇总输入快照，RowIDs 取自已有源行映射。每列 Contributes 是对 ParentRows 的 logical 掩码，各统计共享成员清单。countMissing 标记缺失行，countDistinct 标记所有参与去重的有效行，proportion 标记分母行。掩码表示进入计算的行，单样本标准差可能仍未定义。
- 如果再次聚合，SourceLengths 按直接父行记录每段原始行数。此时用 repelem(M.Contributes.Avg,M.SourceLengths) 扩展到组成员来源，具体列名须对应当前表达式。原始成员不等于上游实际贡献者，精确审计需沿 ParentID 查上游 Members 和目标列掩码。源引用可重复，不自动去重。
- 汇总后 Filter 同步裁剪 RowIDs 与 Members，ParentID 仍指该次汇总输入。最新操作的直接父条目见 e.Provenance.ParentIDs。Select 和 Mutate 保留行映射。没有映射的手动派生输入仍被拒绝。暂不支持跨工作区或多源 Match。

## 诊断

r.Diagnostics.Handler 的 InputRows、OutputRows 为输入输出行数。Group.Count、Sizes 给出组数与每组行数，未分组视为一组。MissingRows、ExcludedRows 报告键缺失与排除数。分组数量按观察到的组合计算。

Statistics.(输出名) 包含 Method 及按组排列的 Valid、Missing、Contributors、MissingWeights、InvalidWeights、Numerator、Denominator、Undefined、Nonfinite。Valid 和 Missing 仅依赖观测列，countRows 将每行视为有效。权重异常另计。Numerator 用于比例，Denominator 报告比例分母、权重和、均值有效数或方差及标准差除数。无适用分母时为 NaN。Undefined 检测 NaN，Nonfinite 同时标记 Inf。详细参数见 r.Request.Parameters，操作历史见 g.History。

存储开销随成员数及表达式数增长，掩码避免逐列重复存储完整行号。没有跨会话全局 ID 或自动推导任意自定义回调的贡献关系。
