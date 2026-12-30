# 18 · Mutate 逐行增列

沿用 [16](16_select_operator.md) 的 events。以下完整链路保留恰好半秒的事件。

```matlab
g.execute('Mutate','duration','events',struct('Name','D'),'dur');
c = struct('Op','ge','Column','D','Value',.5);
g.execute('Filter','where','dur',struct('Condition',c),'long');
p = struct('Name','Milliseconds','Left',struct('Column','D'),'Right',1000);
[e,r] = g.execute('Mutate','multiply','long',p,'ms');
% e.Variable.Data.Milliseconds = [500;1000]
% e.Variable.Metadata.Workbench.RowIDs = [2;3]
```

[transform](../extensions/data_workbench/+vizseekwb/private/transform.m) 每次追加一列。必填 Name 为合法 MATLAB 标识符，与当前列和 Context 中的源键均不得重名。列引用写为 struct('Column','D')，裸标量是常量。列名、工作区输出名独立校验。

|mode|除 Name 外的参数|计算与异常|
|---|---|---|
|add、subtract、multiply|Left、Right|两侧可用列引用或数值标量，逐行加、减、乘|
|divide、ratio|Left、Right|左除以右，零分母返回 NaN，统计 ZeroDenominators|
|duration|无|OffsetSec 减 OnsetSec，单位秒。非有限边界、终点小于或等于起点返回 NaN，统计 InvalidIntervals|
|abs、log、sqrt|Column 列名|绝对值、自然对数、平方根。log 非正或 sqrt 负数返回 NaN，统计 InvalidDomain|
|ifelse|Condition、Then、Else|用 [Filter 条件](17_filter_operator.md)，两分支为同类列引用或标量，未知条件返回缺失|
|map|Column、Keys、Values|等长非空向量，键唯一且非缺失。未命中返回缺失，Unmapped 只计非缺失未命中项|
|constant|Value|复制标量至每行|
|bin|Column、Edges|严格递增数值边界，discretize 从 1 编号，左闭右开，最后一箱含右端。越界为 NaN，统计 OutOfRange|

```matlab
p = struct('Name','Label','Column','Code','Keys',[1 2],'Values',["A" "B"]);
a = g.execute('Mutate','map','events',p,'labels'); % A B B <missing>
p = struct('Name','Band','Column','D','Edges',[0 .5 1]);
b = g.execute('Mutate','bin','dur',p,'bands'); % 1 2 2 1
```

列为单值实数、logical 或 string，映射文本用 string 向量。数值和 logical 转 double，整数绝对值达到 flintmax 时拒绝转换。一般算术沿用 MATLAB 的 NaN 传播和溢出行为。空表仍创建有类型的零行列。诊断见 r.Diagnostics.Handler.Transform，包括 Column 和输出 MissingRows。保留所有行的来源，源单位仅描述原数据，新列无自动单位推导。详见 [验证记录](19_sprint2_validation.md)。
