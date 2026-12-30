# 28 · OP08 Sequence

从项目根目录运行。调用形式为 [e,r] = g.execute('Sequence',mode,input,p,output)。输入一个工作区名称，参数是标量 struct。输出 e.Variable.Data 为普通 table，诊断见 r.Diagnostics.Handler。实现见 [sequenceRows.m](../extensions/data_workbench/+vizseekwb/private/sequenceRows.m)。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
x = [0 1 1;1.5 2 2;3 4 1;10 11 1];
m = struct('SubjectID',3,'TrialID',[1;1;1;2]);
w.registerOriginal('src',vizseekwb.DataAdapter('cevent',x,m));
p = struct('Order','onset','Columns',["OnsetSec","Code"],'Names',["NextOn","NextCode"]);
[e,r] = g.execute('Sequence','pair','src',p,'pairs');
% [e.Variable.Data.Code e.Variable.Data.NextCode] = [1 2;2 1]
p.Offset = 2;
g.execute('Sequence','next','src',p,'lead2');
p.Names = ["PrevOn","PrevCode"];
g.execute('Sequence','previous','src',p,'lag2');
q = struct('Order','onset','Difference',["OffsetSec","OnsetSec"],'Name','GapSec');
a = g.execute('Sequence','gap','src',q,'gaps');
% a.Variable.Data.GapSec = [0.5;1]
c = struct('Order','onset','Category','Code','Missing','break');
g.execute('Sequence','transition','src',c,'transitions');
c.MaxGap = .5;
g.execute('Sequence','run','src',c,'runs');
```

## 参数与输出

各模式必填 Order。可选 OrderBy、Partition、SingleScope、TimeFields、Units 的限制见 [29](29_sequence_ordering_and_partitioning.md)。列列表使用 string 向量或单个文本名称。所有输出都保留当前行的字段并新增 SequenceID、SequencePosition。名称冲突、未知参数和不兼容列会报错。当前侧字段可先用 Select 选择。

|mode|专用字段|结果|
|---|---|---|
|previous、next|Columns、Names，Offset 默认 1|按分区内位置引用前或后第 k 行。Offset 须为正整数，两个名称列表等长。保持输入行数与行序|
|pair|Columns、Names|每对相邻行一条记录，追加下一行指定字段。每个非空序列有 n−1 对|
|gap|Difference、Name|相邻对的秒差，列名由 Name 指定|
|transition|Category、Missing，可选 ExcludeSelf|每对追加 From、To，默认保留相同类别。ExcludeSelf=true 去掉自转移|
|run|Category、Missing，可选 MaxGap|按原行序追加 RunID、RunPosition、RunLength，首末成员见 [30](30_sequence_provenance.md)|

previous、next 的边界引用保留为缺失，数值和 logical 引用转 double，用 NaN；string 用 missing，categorical 用未定义值。Offset 表示行距，和时间间隔无关。pair 无配对成员时返回零行。不会插值、补样本或自动跨越单例序列。

## 时间差

Difference 是 [当前列名, 下一列名]，结果为下一行指定值减当前行指定值。原始事件字段支持以下四种组合。

|Difference|计算|
|---|---|
|["OffsetSec","OnsetSec"]|下一起点 − 当前终点|
|["OnsetSec","OnsetSec"]|下一起点 − 当前起点|
|["OffsetSec","OffsetSec"]|下一终点 − 当前终点|
|["OnsetSec","OffsetSec"]|下一终点 − 当前起点|

cont、cstream 使用 ["TimeSec","TimeSec"]。普通表例如 TimeFields=["Start","Stop"]、Units='s'、Difference=["Stop","Start"]。非有限时间作为缺失，相关差值为 NaN。保留负值和零，不套用容差，不自动修复反向区间。负差在自定义顺序下未必是重叠，重叠诊断单独按区间正长度交集计算。

## 类别与连续段

Category 指定每行一个值的实数、logical、string 或 categorical 列。Missing 必须显式选择。

- break 丢弃触及缺失的转移，不将两侧重新连接。run 中每条缺失记录为独立单例。
- include 保留缺失类别，相邻两个缺失按同一类别处理，自转移排除也适用。
- error 在输入列含缺失时拒绝操作。

run 按精确相等形成连续段，ID 在本次操作内从 1 递增。MaxGap 为非负有限秒数，事件用下一起点减当前终点，采样用相邻时间戳之差。差值等于阈值仍连续，超过阈值或差值缺失则中断，负差可连续。省略 MaxGap 时只比较类别及分区。RunLength 记录条数，不能作为经过秒数或区间时长和。原区间不会合并。

转移次数与概率沿用既有算子。见 [testTransitionProbability](../extensions/data_workbench/tests/testSequence.m)，先筛 From=1，通过 Aggregate countRows 取得该条件下转移总数，再按 To 分组计数，用 Mutate ratio 除以显式总数。分母取决于缺失和自转移政策。
