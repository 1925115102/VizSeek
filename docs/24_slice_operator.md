# 24 · OP03 Slice

[OperationEngine.execute](../extensions/data_workbench/+vizseekwb/OperationEngine.m) 接收一个源变量，event、relative 另需一个已登记的 event 或 cevent 锚点变量。所有时间用实验秒。输出是新 table 快照，源矩阵保持不变。内置调用不传回调。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
m = struct('SubjectID',1,'TrialID',12,'TrialTimesSec',[0 6]);
w.registerOriginal('x',vizseekwb.DataAdapter('cont',[1 4;2 5;3 6],m));
w.registerOriginal('a',vizseekwb.DataAdapter('event',[2 3],m));
p = struct('Policy','clip');
[e,r] = g.execute('Slice','absolute','x',struct('Policy','clip','Bounds',[1 3]),'abs');
% e.Variable.Data.TimeSec = [1;2]
g.execute('Slice','trial','x',p,'trialData');
g.execute('Slice','event',["x","a"],p,'eventData');
p.Reference = 'onset'; p.Offsets = [-1 1]; p.RelativeTime = true;
z = g.execute('Slice','relative',["x","a"],p,'around');
% z.Variable.Data.RelativeTimeSec = [-1;0]
p.Reference = 'interval'; p.Origin = 'offset'; p.TrialBounds = [0 6];
g.execute('Slice','relative',["x","a"],p,'extended');
```

## 模式与参数

参数为标量 struct，字段区分大小写。Policy 必填，见 [25](25_temporal_boundary_policies.md)。未声明的字段会报错。

|mode|参数与行为|
|---|---|
|absolute|Bounds 为 N×2 的 [起点 终点]，每行一个窗口|
|trial|可显式传 Bounds，缺省取源 Metadata.TrialTimesSec。ValidTrialRows 仅作为原始试次行引用|
|event|锚点每行定义一个窗口，保留锚点原序，包括无效区间|
|relative|Reference 取 onset、offset、interval。Offsets 必填 1×2，按秒有符号相加。点参考两端均从同一点计算，区间参考分别从起点和终点计算，例如 [-1 2] 前扩 1 秒、后扩 2 秒|

- relative 可设 RelativeTime=true。点参考自动用对应点为原点。interval 必须另传 Origin='onset' 或 'offset' 才能输出相对时间。输出 RelativeTimeSec 或 RelativeOnsetSec、RelativeOffsetSec，不替换绝对时间。
- event、relative 可传 N×2 TrialBounds，每个锚点指定所属试次的真实边界。锚点须完整位于该试次，窗口按交集缩短。Coverage 是独立的 N×2 观察范围，详见 [26](26_slice_provenance_and_windows.md)。
- cont、cstream 固定读取 TimeSec，event、cevent 固定读取 OnsetSec 与 OffsetSec。经过 Select 后仍须保留对应列。普通 table 必须声明 Units='s' 和 TimeFields="Stamp" 或 ["Begin","End"]。时间列须为单值实数；如 VariableUnits 非空，仅接受 s、sec、second、seconds（忽略大小写）。无自动换算。输出列同名冲突会失败。

## 身份隔离

[实现 sliceRows.m](../extensions/data_workbench/+vizseekwb/private/sliceRows.m) 核对源和锚点的表列、Metadata、Workbench.Context。键支持数值或 string，已声明的键不能缺失或自相矛盾。按主体再按试次筛掉不相符候选，记录冲突次数。SubjectID、TrialID 在 absolute 和 trial 可显式提供标量或逐窗向量。单一源身份可沿用，多身份须指明目标。多试次窗口与已标记的源行配合时需明确 TrialID。不能从试次顺序推断类别。

锚点模式缺少双方同一身份字段时，须显式 SharedScope=true 确认该维度共用同一范围，或为缺失的试次维度提供 TrialBounds。SharedScope 不允许跳过已有键冲突。单边缺键通常失败。源无逐行试次键时，trial 窗口或 TrialBounds 可按实验时间限制；已知多个 TrialTimesSec 时有效窗口必须完整落在唯一试次内。跨不同 TrialID 的重叠窗口须有源行试次键。若试次各自从 0 计时，仅凭区间无法区分，调用方必须提供行键。不要将多主体无键表当作单一来源。

不支持对已汇总或已 Slice 的结果再切片。普通表仅可做源，锚点须来自行为事件类型。无时间校正、重采样、Match、Sequence 或 UI 改动。
