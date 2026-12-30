# 25 · 时间边界与异常

[实现 sliceRows.m](../extensions/data_workbench/+vizseekwb/private/sliceRows.m) 使用半开窗口 [L,H)，区间事件为 [a,b)。逐值使用 MATLAB 比较，不做 eps 扩张、四舍五入或历史容差补偿。浮点计算结果在边界两侧可能不同。所有偏移均由调用者显式指定。

采样点只需 L ≤ t < H。五种 Policy 对点数据共用这一规则。相同时间的样本各自保留，无插值、边界补点或排序。区间规则如下。

|Policy|入选条件|输出绝对坐标|
|---|---|---|
|clip|a < H 且 b > L|[max(a,L), min(b,H))|
|overlap|a < H 且 b > L|原区间|
|contained|a ≥ L 且 b ≤ H|原区间|
|onsetWithin|L ≤ a < H|原区间|
|offsetWithin|L < b ≤ H|原区间|

终点判定采用左开右闭，使恰好结束于 H 的事件归入当前窗口。仅触碰左边界或右边界均不入选。非 clip 模式可返回超出窗口的时间，若计算窗内时长应先用 clip，再运行 Mutate duration。已有衍生时长列不会自动重算。相对时间按输出坐标减去原锚点参考值，试次裁剪不会平移原点。

示例窗口 [1,3) 内，事件 [0,1)、[3,4) 均排除。[0,4) 在 clip 下输出 [1,3)，在 overlap 下保留 [0,4)，其余三种策略均排除。[1,3) 本身在所有模式入选且不标记裁剪。

## 无效值

- 源时间 NaN、Inf 按行计入 MissingTemporalRows 并跳过。有限但 b ≤ a 的零或负时长事件计入 InvalidIntervals 并跳过。类别或测量值缺失不会自动删除有合法时间的行。
- 非有限、等宽为零或逆序请求、无效锚点、无有效试次交集均登记 invalid。Effective 为 NaN，原请求保留。合法窗口找不到源行则置 Empty。零个锚点产生零个窗口。
- 矩阵形状错误、参数缺失、不支持的单位、身份歧义等属于调用错误。引擎记录 failed 并抛出异常，工作区不会新增部分结果。
- 未指定 Coverage 时不根据事件首尾猜测观察期。Coverage 用于审计，不自动裁剪、补零或改变入选集合。

完整断言见 [testSlice.m](../extensions/data_workbench/tests/testSlice.m) 的 testPolicies、testSamples、testRelative 和 testEmpty。
