# 20 · OP05 Group

[partitionRows.m](../extensions/data_workbench/+vizseekwb/private/partitionRows.m) 对每个键分别编码，再按组合首次出现的顺序编号。编号从 1 开始，组内保留输入顺序。原始表和时间值均不变。以下示例可从项目根目录运行，并接续 [21](21_aggregate_operator.md)。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
raw = [0 1 2;0 .25 2;0 3 2;0 2 1;0 4 1;0 .5 2];
m = struct('SubjectID',[2;2;2;2;2;1],'TrialID',[1;1;1;2;2;1]);
w.registerOriginal('src',vizseekwb.DataAdapter('cevent',raw,m));
cols = ["SubjectID","TrialID","Code","OnsetSec","OffsetSec"];
g.execute('Select','include','src',struct('Columns',cols),'a');
g.execute('Mutate','duration','a',struct('Name','D'),'b');
c = struct('Op','ge','Column','D','Value',.5);
g.execute('Filter','where','b',struct('Condition',c),'c');
p = struct('Keys',["SubjectID","TrialID","Code"],'Missing','error');
[h,r] = g.execute('Group','by','c',p,'h');
G = h.Variable.Metadata.Workbench.Group;
keys = h.Variable.Data(G.First,G.Keys);
sizes = G.Sizes;                  % [2;2;1]
second = h.Variable.Data(G.ID==2,:);
g.execute('Group','ungroup','h',struct(),'flat');
```

Code 在本合成例中代表 Object。Keys 为单个名称或非空名称向量，可用 string、char 名称或 cell 名称列表。每个键须存在且唯一，每行一个实数、logical、string 或 categorical。按值精确匹配，空文本、0 和 Inf 均为有效键。缺失遵循 ismissing，包括 NaN、缺失 string 和未定义类别。

|必填 Missing|效果|
|---|---|
|include|缺失作为该键独立取值，其他键仍参与区分|
|exclude|缺任一键的行 ID 为 0，留在数据里，汇总时跳过|
|error|发现缺失即失败，输出名保持可用|

r.Diagnostics.Handler 提供 InputRows、OutputRows 和 Group。Group 含 Keys、Missing、Count、Sizes、MissingByKey、MissingRows、ExcludedRows。MissingRows 按行去重，MissingByKey 按键顺序统计。完整 G 另含每行 ID 与每组首行 First。没有观察值的类别不生成空组。

## 生命周期

[runOperator.m](../extensions/data_workbench/+vizseekwb/private/runOperator.m) 在 Filter 后按剩余行重建分组，ID 可能改变。Select 保留全部键时沿用分组，移除任一键时清除整个定义并设置 GroupCleared=true。Mutate 仅追加列，重名写入会失败。要改变键值，可生成新列再以新键调用 by。再次 by 替换原分组。ungroup 接受空标量 struct，删除分组而保留所有行，含原 ID 为 0 的行。Aggregate 消耗分组，输出未分组表。任意外部回调如自行修改行或键，须主动丢弃或重建分组。

新增 categorical 支持限于数据存储、分组及统计计数。Sprint 2 的比较及算术列类型限制仍适用。
