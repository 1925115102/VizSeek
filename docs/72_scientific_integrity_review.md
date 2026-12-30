# 72 · 科学完整性审查

范围为 +vizseekwb/operatorRegistry.m 的 34 个 mode、parameterEditor、summaryEditor、temporalEditor、statPolicy、私有运算函数和 verification 的回调断言。以下是实现与解释的对照，未穷举所有参数组合。只调整检查视图、恢复与提示，未改变数值算法。

|模式（计数）|实际解释与验收时应确认的选择|
|---|---|
|Select include / exclude / reorder (3)|按列保留、删除或重排。可见身份消失不表示底层范围消失。筛列后重新确认组键及后续所需时间列。|
|Filter where (1)|组合 and/or/not、range 与 ismissing。range 缺省两端包含。明确处理缺失，不能靠取反推断观察充分。注意嵌套层级及拒绝行的角色。|
|Slice absolute / trial (2)|给定秒界，trial 需要正确试次范围。默认解释起点含终点不含，offsetWithin 反向开闭。跨主体的同秒坐标不可当成同一录制。|
|Slice event / relative (2)|使用锚点区间或明示参考点和偏移。clip 会改有效边界，旧时长列不自动更新，已补充提示。overlap 保留整条，contained 要求完整包含。点不插值，重叠窗允许同一事件多次出现。|
|Match key (1)|重复键可展开多对。核查 Join、MissingKey、Cardinality、Violation 和 Limit。report 只报告，不能当去重。|
|Match category (1)|same、different、mapped、target 的筛选或标签含义不同。核对左右字典、缺失与 unmapped 策略。数值相同不证明语义相同。|
|Match temporal (1)|检查关系方向、单位、隐式范围及候选数。first/last/topK 需排序，nearest 与 maxOverlap 目标不同。exclusive 按左输入贪心，非全局最优。allow 可复用。未匹配可能是未知覆盖、无候选或选择竞争。|
|Match registry (1)|每个请求一行，区别于展开事件行。以 Registry 为左侧保留空窗。只对确认可观察且确为空的结果显式补零。|
|Group by / ungroup (2)|仅增删分组声明。Missing include/exclude/error 影响后续成员。检查分组键是否包含需要的主体、试次、窗，避免重复 WindowID 跨来源合并。|
|Mutate add / subtract / multiply / divide / ratio (5)|按行运算，核对左右顺序、单位、零分母与非有限诊断。ratio 不替研究者选择有效分母。|
|Mutate duration / abs / log / sqrt (4)|秒终点减起点，先裁再算。abs 会抹去方向，log、sqrt 核对定义域和缺失。|
|Mutate constant / ifelse / map / bin (4)|常量与条件分支不会推断科学含义。确认缺失走向、映射遗漏与边界。bin 使用 discretize，通常左闭右开且最后含右端，历史左开右闭另设 range。|
|Aggregate summary (1)|未分组汇总全表。按人分组后再等权汇总和按事件直接汇总回答不同问题。Analysis 按表达式查分母、缺失和贡献。|
|Sequence previous / next (2)|核对 Order、Offset 与 Partition。相同排序值要确认输入顺序能否作为破同序依据。边缘邻居缺失。|
|Sequence pair / gap / transition (3)|先排序分区再相邻。gap 按下一项指定值减当前指定值，重叠可为负。排除自转移不同于先筛同类再配对。|
|Sequence run (1)|检查类别、Missing、MaxGap 与分段端点。连续段长度不能直接解释为唯一时间覆盖。|

### 16 种统计方法

- countRows 包括缺失。countMissing 计缺失。countValid、countDistinct 跳过缺失，后者按不同值计。没有有效值时后两者为 0。
- sum、mean、median、min、max、quantile、iqr、mad 在有效样本上计算，无有效观测返回 NaN。quantile 按 MATLAB 概率，iqr 取四分位差，mad 为未经缩放的中位绝对离差。相交区间 sum 可以重复计算。
- std、variance 区分 sample 的 n−1 与 population 的 n。weightedMean 须人工确认 Weight，跳过缺失或零权重，负或无限权重使组无效。proportion 取二元 1 的数量除以 rows 或 valid。零分母为 NaN。不存在的组不会自动生成。
- verifySummaries 比较 16 种方法的 UI 与引擎，UnitEvents 按有效事件 1/4、按主体 (0+1)/2。相同引擎对照只证明传参一致，合成手算例另提供独立证据。

### 使用前复核

SingleScope / SharedScope 是人为声明，不能补造身份。逐项检查实际输入和隐藏上下文，特别是缺身份、重复键、跨实验和同一物理事件重复出现时。示意预览不代表实测覆盖。Diagnostics 中计数按相应阶段解释，成员、候选、输出和贡献不互换。检查原始来源、分母和缺失后才报告数值。以上判断参照文档 27、31、36、42、56–69 及本轮 [工作流证据](71_historical_workflow_acceptance.md)。
