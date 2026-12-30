# 33 · 关系与候选选择

## 类别

```matlab
p = struct('Join','inner','Reuse','allow','Keys',["SubjectID","SubjectID"]);
p.Category = struct('Left','TargetCode','Right','GazeCode','Rule','target','Missing','label');
p.Category.Map = table([1;2],["cup";"ball"],'VariableNames',{'Left','Right'});
p.Category.Unmapped = 'label';
% [e,r] = g.execute('Match','category',["targets","gaze"],p,'classified');
```

同一右记录可随锚点变为 Target 或 Other。Mutate map 仅依赖本行。Rule=same 保留相等或映射命中项，different 保留相反项，mapped 要求显式映射并保留命中项，target 分类且保留两类。CategoryRelation 记录标签。两个编码体系语义不同即使均为数字，也应显式传 Map。无映射时数值与文本不能直接比较。未定义实验特定类别。

Map 为恰含 Left 和 Right 两列的 MATLAB table，或同名标量 struct 包含两列。引擎把 table 验证并转为列式 struct 写入历史。映射允许多对多，重复映射不会复制候选。两端均属于映射各自值域且组合未命中时为 Other，任一端不在值域为 Unmapped。映射中禁止缺失。Missing 必填，有 Map 还须填 Unmapped。二者均可用 exclude、error 或仅 target 可用的 label。缺失优先于未映射。

## 时间

```matlab
p = struct('Join','left','Reuse','allow','Selection','first','OrderBy','OnsetSec');
p.Time = struct('Left',["OnsetSec","Stop"],'Right',["OnsetSec","OffsetSec"], ...
    'Units','s','Relation','startsWithin');
p.Category = struct('Left','Code','Right','Code','Rule','same','Missing','exclude');
% [e,r] = g.execute('Match','temporal',["windows","attention"],p,'first');
```

Time.Left 和 Time.Right 各自声明一个点列名或两个起止列名。必须为实数列并声明 Units='s'。表的 VariableUnits 若有值仅接受秒单位 s、sec、second、seconds。没有隐式时间转换。沿用 [25](25_temporal_boundary_policies.md)，记左区间 [a,b)，右区间 [x,y)。单点左取 a=b，单点右取 x=y，显式双列的零时长区间无效。

|Relation|右候选相对左锚点的条件|
|---|---|
|overlap|a < y 且 x < b，交集时长严格为正|
|contains|左含右，a ≤ x 且 y ≤ b|
|containedBy|右含左，x ≤ a 且 b ≤ y|
|coversOnset|右区间覆盖左起点或采样点，x ≤ a < y|
|coversOffset|右区间覆盖左终点，x < b ≤ y|
|startsWithin|右起点或采样点位于左区间，a ≤ x < b|
|endsWithin|右终点位于左区间，a < y ≤ b|
|before|右结束早于或恰好接触左起点，y ≤ a|
|after|右开始晚于或恰好接触左终点，x ≥ b|
|relative|右起点位于 [origin+lo,origin+hi)，另传 Reference='start' 或 'end' 及 Offsets=[lo hi]，lo < hi|

overlap、contains、containedBy、coversOffset、endsWithin 及 maxOverlap 需要双区间。只有端点接触的事件没有正时长重叠。非有限时间或反向、零时长区间不参与选择。双区间输出 OverlapStart、OverlapEnd、OverlapSeconds，没有正交集时边界为 NaN、时长 0。未匹配行三个字段均缺失。不插值、不修改实验坐标、不加容差。

## 排序与选择

条件筛完后，以每个左输入行为单位执行。all 按右输入行号升序保留全部。first 与 last 要求 OrderBy 指定右侧数值列，分别取最小、最大。topK 对同一字段升序取前 K，K 为正整数。nearest 最小化 abs(x−a)，SignedDistance 始终保留有符号的 x−a。maxOverlap 最大化 max(0,min(b,y)−max(a,x))，请结合 overlap 限定正交集。排名字段缺失或非有限时整个操作失败。并列时取较小的右输入行号。

Reuse='allow' 允许多个左行选择同一右行。exclusive 要求显式 Assignment='leftInput'，按左行号先后分配，已占用项跳过后继续寻找可用候选。独占单位为右侧工作区输入行，Slice 的不同命中是不同输入行。无全局最优保证。
