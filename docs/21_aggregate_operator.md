# 21 · OP07 Aggregate

接续 [20 的工作区](20_group_operator.md)。每个表达式为标量 struct。Expressions 必须是非空 cell 向量，构造外层标量 struct 时需再包一层 cell。输入名称换为 flat 即全表汇总。

```matlab
a = @(method,name) struct('Method',method,'Name',name,'Column','D');
sd = a('std','SD'); sd.Normalization = 'sample';
expr = {struct('Method','countRows','Name','N'),a('sum','Total'), ...
    a('mean','Avg'),a('median','Med'),sd,a('countValid','Valid')};
[e,r] = g.execute('Aggregate','summary','h',struct('Expressions',{expr}),'result');
T = e.Variable.Data;                  % 普通 MATLAB table
audit = r.Diagnostics.Handler;
audit.Statistics.SD.Denominator        % [1;1;0]
```

[实现 summarizeRows.m](../extensions/data_workbench/+vizseekwb/private/summarizeRows.m) 按组首次出现顺序输出，键列在前，随后每个表达式一个 double 列。Name 必须是合法且唯一的 MATLAB 标识符，不能与输出键重名。Method 区分大小写。除 countRows 外均需 Column。参数数量及字段精确匹配，不接收代码。各表达式独立处理同一输入。

|Method|附加参数及定义|
|---|---|
|countRows|只传 Method、Name。统计全部组成员|
|countValid、countMissing|分别统计指定列非缺失、缺失行|
|countDistinct|非缺失值去重后计数，重复行仍参与去重|
|sum、mean、median、min、max|非缺失观察值的和、算术平均、中位数、最小及最大值|
|variance、std|Normalization 必填。sample 用 n−1，population 用 n。std 为对应标准差，样本仅一项时为 NaN|
|quantile|Probability 为 [0,1] 标量。使用 R2024b quantile，升序第 i 个值位于 (i−0.5)/n，点间线性插值，两端截到极值|
|iqr|同法计算 Q(.75)−Q(.25)|
|mad|median(abs(x−median(x)))，不乘正态校正系数|
|weightedMean|Weight 指定权重列。正权重归一化后乘观察值求和|
|proportion|Column 必须为 0/1 指示列，Denominator 必填 rows 或 valid|

```matlab
q = struct('Method','quantile','Name','Q90','Column','D','Probability',.9);
wm = struct('Method','weightedMean','Name','Weighted','Column','X','Weight','W');
pr = struct('Method','proportion','Name','Share','Column','Hit','Denominator','valid');
% 后两项需另有 X、W、Hit 列。完整输入见 testGroups/testWeights。
```

## 缺失与边界

- 未分组空表返回一行。分组空表或键全部排除返回零行。空集和全缺失列的有效数、不同值数为 0，求和等数值统计为 NaN。countMissing 仍按真实缺失行计数。
- proportion 分子为值等于 1 的行数。valid 分母仅计非缺失，rows 分母包含缺失。例 [1,0,NaN] 对应 1/2 与 1/3。全缺失且非空时 rows 的结果为 0，valid 为 NaN。分母为 0 时结果始终为 NaN。整列校验二值性，包括分组排除行。
- 权重缺失、观测缺失或权重为 0 的行不贡献。组内任一负权重或无穷权重使整组加权均值为 NaN，即使对应观测缺失。有效权重和为零或非有限也返回 NaN。输入数据保持不变。
- 计数支持实数、logical、string、categorical。其余方法要求单列实数或 logical，转 double；整数绝对值达到 flintmax 时拒绝。NaN 视作缺失，Inf 在普通数值统计中沿用 MATLAB 行为。类别编码如 Code 是数值时，调用者需判断取均值是否有意义。
- cont、cstream 每行通常为一次采样。cevent、event 每行若代表一个事件，countRows 才表示事件数。过滤前后的事件数也可能不同。sum(D) 会重复计算重叠时段，例如 [0,1] 与 [0,3] 合计 4 秒，时间并集为 3 秒。本算子不合并区间，不做时间加权或重采样。

诊断和行引用见 [22](22_aggregation_provenance.md)。
