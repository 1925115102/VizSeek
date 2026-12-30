# 57 · 统计贡献与分析单位

点击汇总结果的 Analysis。下拉框选统计列，Result row 设为 0 查看结果行诊断，设为从 1 开始的行号查看成员。检查页每次最多 50 行。宽表向右滚动查看其余字段。当前结果已取消活动分组，Analysis 仍显示产生该结果时的输入键和方法。

![统计诊断](ui73b/diagnostics.png)

[analysisPage](../extensions/data_workbench/+vizseekwb/analysisPage.m) 从 History.Diagnostics.Handler.Group、Statistics 和 Metadata.Workbench.Members、RowIDs 提取信息。Members 是分组人数或记录数，具体取决于父表每行含义。Contributors 是引擎选中的贡献行数。Valid 和 Missing 描述统计输入列，countRows 使用全有效行标记。Undefined 标出 NaN，Nonfinite 还包含无穷。Numerator、Denominator 和权重诊断按方法显示。

![原始行及贡献标记](ui73b/members.png)

ParentRow 指向直接父表，OriginalRow 为原始来源行号。ParentContributes 使用所选表达式的掩码。二次汇总按 SourceLengths 对齐，父行参与均值不代表其全部原始记录都参与了第一层比例计算。应回到上层结果检查。当前界面不展开 Match 双侧链路或 Sequence 的所有角色。多层大组追溯仍需读取父行长度向量。

- 全缺失时有效数与不同值数为 0，普通数值统计含 sum 为 NaN。分组空表输出零行，未分组空表输出一行。样本统计 n=1 时分母为 0，结果 NaN。
- weightedMean 排除观测缺失、权重缺失和零权重。组内任意负或无穷权重使整组无定义。有效权重和为零或非有限时也返回 NaN。InvalidWeights 与 MissingWeights 分列显示。
- proportion 分子为 1 的数量。valid 只用非缺失行，rows 包含缺失行。零分母返回 NaN。全缺失非空组用 rows 会得到 0，不能与 valid 的 NaN 混淆。
- Duration 的 sum 是事件时长之和。重叠时间可重复计入，没有计算唯一区间覆盖。

## 两种权重回答不同问题

运行 `launchDataWorkbench('units')`，选择 UnitEvents。数据来自 [testCoreReview 的 testStatisticalUnit](../extensions/data_workbench/tests/testCoreReview.m)。Subject 1 有 0、0、0，Subject 2 有 1 和 NaN。

1. 直接用 proportion(Value)，分母 valid。四条有效记录里一条为 1，得到 **0.25**。
2. 从 UnitEvents 按 SubjectID 分组，按同样方法得到 0/3 与 1/1。对结果列 P 直接求 mean，分母为两个有效被试，得到 **0.50**。

![事件加权](ui73b/events.png)
![被试内分母](ui73b/rates.png)
![被试等权](ui73b/equal.png)

前者让有效事件较多的被试有更高权重，后者让每个有有效比例的被试权重相同。选择取决于研究问题。SubjectID、TrialID、WindowID 只标识显式分组层级，不能证明统计独立性或研究设计有效。
