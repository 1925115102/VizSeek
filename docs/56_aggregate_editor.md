# 56 · Aggregate / summary

[summaryEditor](../extensions/data_workbench/+vizseekwb/summaryEditor.m) 沿用 read 回调、零行 schema、registry 与 changeMode 生命周期。选择 Aggregate 后，上方 Analysis context 显示当前输入、记录数、分组键、组数与缺失键策略。分组输入每组输出一行，未分组输出一行。下拉框切换表达式，Add 追加、Duplicate 复制到末尾、Remove 删除当前项并至少保留一项。命名须为合法 MATLAB 标识符，不能重复或与分组键冲突。Reset 重建草稿，切换方法重置专用参数。Command Preview 按传入顺序显示所有表达式和策略，可滚动阅读。

![四项统计的编辑界面](ui73b/expressions.png)

## 16 种方法

全部使用 [operatorRegistry](../extensions/data_workbench/+vizseekwb/operatorRegistry.m) 的 Expressions.Children。每项有 Name 和 Method，除 countRows 外必须有 Column。以下每种方法均通过合成 UI 与直接引擎对照。

|Method|参数与固定定义|
|---|---|
|countRows|所有成员，包括观测缺失行|
|countValid|非缺失记录数|
|countMissing|缺失记录数|
|countDistinct|非缺失不同值数|
|sum|非缺失值求和|
|mean|非缺失均值，分母为有效数|
|median|非缺失中位数|
|std|Normalization 为 sample 或 population|
|variance|同上，分母 n−1 或 n|
|min|非缺失最小值|
|max|非缺失最大值|
|quantile|Probability ∈ [0,1]，调用 MATLAB quantile 默认定义|
|iqr|Q(.75) − Q(.25)|
|mad|median(abs(x−median(x)))，不缩放|
|weightedMean|Weight 指向数值或 logical 列|
|proportion|Denominator 为 valid 或 rows，整列仅允许 0、1、缺失|

首次进入使用注册表示例 countRows。专用选项需要显式序列化。切换方法时 UI 预选 sample、0.5、valid 或当前数值列作权重，这些是可见的草稿初值，非引擎默认值。请核对 Weight，尤其当它与 Column 相同时。没有额外的缺失填充开关。策略说明来自 [statPolicy](../extensions/data_workbench/+vizseekwb/statPolicy.m)，实际计算全部由 [summarizeRows](../extensions/data_workbench/+vizseekwb/private/summarizeRows.m) 完成。

```matlab
a = struct('Name','Events','Method','countRows');
b = struct('Name','MeanSec','Method','mean','Column','Duration');
session.execute('Aggregate','summary','Grouped',struct('Expressions',{{a,b}}),'Summary');
```

编辑只更新参数与描述。点击 Execute 后走 session.execute，选中新结果并展示 Table。Undo、Redo 复用已存结果，Revise 恢复原输入和有序表达式，自动建议新名称。失败不会移动撤销游标。旧式非 cell 行向量、额外字段及无法保真的配置不支持。只验证当前应用产生的历史和内置演示。
