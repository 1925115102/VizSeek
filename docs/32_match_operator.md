# 32 · OP04 Match 接口

从项目根目录运行。Match 是一个双输入算子，左边是锚点，右边是候选。结果为新登记的普通 MATLAB table 快照。示例的评估表使用不同键名，并保留没有评估记录的受试者。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
A = table([1;2],[.4;.7],'VariableNames',{'SubjectID','Looking'});
B = table(1,18,'VariableNames',{'Who','Vocabulary'});
w.registerOriginal('behavior',vizseekwb.DataAdapter('table',A));
w.registerOriginal('assessment',vizseekwb.DataAdapter('table',B));
p = struct('Join','left','Reuse','allow','Keys',["SubjectID","Who"]);
p.Cardinality = 'oneToOne';
[e,r] = g.execute('Match','key',["behavior","assessment"],p,'combined');
T = e.Variable.Data;             % T.R_Vocabulary = [18;NaN]
d = r.Diagnostics.Handler;
```

## 参数契约

使用标量 struct，名称区分大小写，未知字段报错。mode 为 key、category 或 temporal，分别要求 Keys、Category 或 Time。可同时指定这些条件，按交集处理。没有 Time 时必须声明 Keys。没有可执行的文本表达式。

|参数|规则|
|---|---|
|Join|必填 inner、left、right、full、semi、anti|
|Reuse|必填 allow 或 exclusive。后者另需 Assignment='leftInput'|
|Keys|N×2 string，每行一对对应列。例如 ["SubjectID","Who";"Session","Visit"]|
|MissingKey|exclude（默认）、equal 或 error|
|Category、Time|结构见 [33](33_match_relationships_and_selection.md)|
|Selection|默认 all，另有 first、last、nearest、maxOverlap、topK。部分需 OrderBy 或 K|
|SingleScope|默认 false。缺少时间匹配身份时的显式同范围声明|
|Coverage|logical 单值或逐锚点向量。true 表示已验证整个分析范围可观测|
|Cardinality、Violation、Limit|见 [34](34_match_cardinality_and_missing_data.md)|
|Prefixes|默认 ["L_","R_"]。例如 ["Child_","Parent_"]|
|LeftNames、RightNames|可分别用 string 向量覆盖该侧全部列名，顺序与该侧表一致，包括时间匹配恢复的身份列|

inner 仅输出选中的配对。left 保留所有左记录，right 保留所有右记录，full 保留两侧未选中记录。semi 每个有选中候选的左记录只输出一次，anti 仅输出没有选中候选的左记录。后二者只输出左列与 MatchStatus。所有模式均在选择后构造结果。默认按左表快照行序、再按选择次序输出。full 最后附加右侧未匹配行。right 按右行号稳定排序。所有输出名须合法且唯一，含 MatchStatus 等系统结果列。

键、类别和排序列要求每行单一值。categorical 按标签匹配，string 区分大小写，logical 和数值按 double 比较。整数绝对值达到 flintmax 的比较列被拒绝。输出支持数值、logical、string、categorical 矩阵列。外连接出现空侧时数值和 logical 提升为 double，以 NaN 表示缺失。文本与类别分别用 missing 和未定义类别。数值 0 是真实值。

## 实现路径

[OperationEngine](../extensions/data_workbench/+vizseekwb/OperationEngine.m) 登记父引用并检查输出名。[matchRows](../extensions/data_workbench/+vizseekwb/private/matchRows.m) 负责校验和构表。依次调用 [matchCandidates](../extensions/data_workbench/+vizseekwb/private/matchCandidates.m) 编码和分桶、[matchConditions](../extensions/data_workbench/+vizseekwb/private/matchConditions.m) 检查类别和时间、[matchSelect](../extensions/data_workbench/+vizseekwb/private/matchSelect.m) 检查基数并选择。单输入辅助模式 registry 见 [35](35_cross_variable_provenance.md)。
