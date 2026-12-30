# 35 · 跨变量来源与窗口表

[matchRows](../extensions/data_workbench/+vizseekwb/private/matchRows.m) 以每侧一份输入映射和每个结果的角色行号表示关系。直接父条目由工作区依赖保护，原始数据不按配对复制到元数据。下例接续 [32](32_match_operator.md)。

```matlab
L = e.Variable.Metadata.Workbench;
M = L.Match;
k = L.MatchIndex(1);
i = M.LeftRows(k); j = M.RightRows(k);
assert(w.get(M.Left.InputName).ID == M.Left.InputID)
leftSources = M.Left.SourceRows(i,:);
if ~isnan(j)
    rightSources = M.Right.SourceRows(j,:);
end
```

- M.Left 和 M.Right 各含 InputID、InputName、SourceID、SourceName、SourceRows。父行号只在相应不可覆盖的 ID 内有意义。M.Mode、M.Parameters 保存条件、排名、复用、默认值和上限。左行是锚点身份。
- 未匹配侧行号为 NaN。semi 与 anti 的右行号也为 NaN，完整选中集合另见 M.RightSets{k}。普通多对多结果每对一行。
- 如有 SubjectID、TrialID、WindowID，按输入行查询。Registry 和 SliceIndex 可追溯窗口命中。SequenceIndex 和 MatchIndex 指向对应父条目的关系快照。汇总行 SourceRows 为 cell，统计贡献掩码沿父条目 Members 查询。嵌套来源逐层按 InputID 查回，不把现有行序或相同时间当作来源证据。
- L.RowIDs 延续左角色的来源，右侧独有行为空引用。完整来源以 L.Match 和 L.MatchIndex 为准。Select、Mutate、Group 保持索引，Filter 裁剪并记录拒绝索引，Aggregate 按组保存 MatchIndex cell。可按 [22](22_aggregation_provenance.md) 的贡献掩码定位实际参与统计的配对。每次 Match 产生未分组的普通表。

## 登记表补全

[windowTable](../extensions/data_workbench/+vizseekwb/private/windowTable.m) 提供单输入辅助接口。以下接续 [27 的命名示例](27_sprint4_validation.md)，s 为切片，summary 是按 WindowID 聚合的结果。

```matlab
g.execute('Match','registry','s',struct(),'registry');
p = struct('Join','left','Keys',["WindowID","WindowID"], ...
    'Reuse','allow','Cardinality','oneToOne');
e = g.execute('Match','key',["registry","summary"],p,'complete');
T = e.Variable.Data;
totalForAnalysis = T.R_Total;
verified = T.MatchStatus=="observedEmpty" & T.L_Selected==0;
totalForAnalysis(verified) = 0;
```

登记表每个请求窗口一行，包括无效、未命中及缺源窗。Requested、Effective 等双列数组保留在各自表变量中。带锚点的登记表同时保存 AnchorName、AnchorID、AnchorSourceID、AnchorRows；无锚点时无原始行为行引用。原登记表不受后续 Filter 影响。上例只在局部分析向量中显式填零。存在原始命中但下游筛光、覆盖不足或缺源时不得照此补零。

时间匹配限未汇总的单来源记录。汇总或既有 Match 结果可继续做显式键连接。当前来源机制依赖同一工作区快照，不支持跨会话身份解析。
