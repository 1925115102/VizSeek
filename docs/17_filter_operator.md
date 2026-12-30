# 17 · Filter 条件筛选

沿用 [16](16_select_operator.md) 的工作区。Filter 唯一模式 where 接受标量 struct，只有 Condition 字段。

```matlab
a = struct('Op','in','Column','Code','Value',[1 2]);
b = struct('Op','range','Column','OffsetSec','Value',[.5 1.25], ...
    'Inclusive',[true false]);
c = struct('Op','and','Args',{{a,b}});
[e,r] = g.execute('Filter','where','events',struct('Condition',c),'kept');
d = r.Diagnostics.Handler;
% e.Variable.Data{:,:} = [2 0 .5;2 0 1]
% [d.InputRows d.OutputRows d.RejectedRows] = [4 2 2]
% d.Rejected.RowIDs = [1;4]
```

## 条件语法

[predicate](../extensions/data_workbench/+vizseekwb/private/predicate.m) 递归检查每个节点，包括逻辑上已能确定结果的分支。字段拼写须精确，未知 Op、额外字段、类型不兼容或列不存在均失败。零行也验证参数。

|Op|除 Op 外的字段|含义|
|---|---|---|
|eq、ne|Column、Value|等于、不等于。标量，浮点精确比较|
|gt、ge、lt、le|Column、Value|大于、大于等于、小于、小于等于。数值标量|
|in|Column、Value|非空数值或 string 向量成员判断|
|range|Column、Value，可选 Inclusive|升序或相等的数值双端点，默认闭区间。两个 logical 分别控制下界、上界|
|ismissing|Column|检测 NaN 或 string missing|
|and、or|Args|至少两个条件组成的 cell 向量|
|not|Args|仅含一个条件的 cell|

参与计算的列每行一个实数、logical 或 string。logical 转 double。文本比较可用 char 标量文本或 string。比较值不可缺失。缺失行在普通比较中为 unknown，ne 和 not 同样保留 unknown。and 遇 false 为 false，or 遇 true 为 true，否则含未知的组合为 unknown。只保留 true。要保留缺失行可将 ismissing 与其他条件用 or 组合。空字符串和 0 均是有效值。

d.Condition 含 Op、TrueRows、FalseRows、UnknownRows，叶节点有 Column，组合节点有 Children。Rejected 含 SourceID、SourceName、RowIDs，涵盖 false 和 unknown。保留行与拒绝行均按输入顺序引用原始行。连续筛选示例见 [19](19_sprint2_validation.md)。
