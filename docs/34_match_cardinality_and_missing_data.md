# 34 · 基数、缺失与资源限制

[matchCandidates](../extensions/data_workbench/+vizseekwb/private/matchCandidates.m) 对左右复合键统一编码，按组合分桶。MissingKey=exclude 令含缺失的行不形成候选，仍可输出未匹配行。equal 明确允许对应位置都缺失的键相等，其余键仍须一致。error 检测到缺失即失败。重复键不会自动去重。

## 身份隔离

有 Time 时核对表列、已保留的 Context、元数据和切片窗口。规范键 SubjectID、TrialID、WindowID 若一侧存在则另一侧也须存在，缺失和冲突元数据会报错。两侧均缺 SubjectID 或 TrialID 时须显式 SingleScope=true 确认该维度共用同一范围。已有身份仍会分桶，不能凭声明合并。已知多试次的未切片来源须有试次键。两侧均有窗口登记且按 WindowID 连接或做时间匹配时，要求登记内容一致。不同编号体系应先提供可靠的统一身份。Role、Child、Parent 不作为受试者身份替代品。示例使用共同 SubjectID 和独立角色变量。

无时间条件时按显式键匹配。双方可见 SubjectID 时还会按该字段隔离，已作为对应键时沿用键政策。TrialID 只在列入 Keys 时限制非时间连接。隐藏列、异名身份和普通表中的非标准键由调用者明确声明。键的值域含义须事先核实。

## 基数与诊断

Cardinality 默认 manyToMany。oneToOne 要求两侧每行最多一个合格对，oneToMany 要求每个右行最多对应一个左行，manyToOne 要求每个左行最多对应一个右行。按条件过滤后、排名或独占之前的配对度数检查。无匹配的重复键不会单独触发基数失败。Violation 默认 error，显式 report 允许继续并记录 CardinalityViolation。

r.Diagnostics.Handler 主要字段如下。

|字段|解释|
|---|---|
|LeftRows、RightRows、CandidatePairs、OutputRows、Expansion|输入行数、分桶展开数、最终输出行数、输出除以 max(1,左行数)|
|DuplicateKeys、MissingKeys、IdentityConflicts|左右显式键多余重复行、缺失行及身份分区排除的组合数|
|MissingCategories、UnmappedCategories、CategoryMismatches|候选对级类别统计，分类模式的 Other 不算被拒|
|InvalidAnchor、InvalidRight、MissingTemporalValues|无效行掩码及左右非有限时间单元格数|
|QualifyingPairs、QualifyingPerAnchor、ConditionRejected|条件过滤后的总数、逐锚点数和条件拒绝总数|
|SelectedPairs、SelectedPerAnchor、SelectionRejected、ExclusiveRejected|选择结果以及按排名限额或独占排除的逐锚点数量|
|MatchedAnchors、UnmatchedAnchors、UnmatchedRight|已配和未配左记录数、没有被选中的右行号|
|CompetingRights、CompetingAnchors、ReusedRights、AssignmentOrder|多锚点竞争的右行、相关左行、实际复用右行及左侧分配顺序|
|Ties、OverlapSeconds|等分排序中的多余并列项数、已选双区间对的交集秒数，顺序为选择顺序|

## 未匹配状态

AnchorStatus 覆盖所有左记录，输出表 MatchStatus 受 Join 控制。matched 表示已选中，rejected 表示存在合格项但未获分配，noCandidate 表示无合格项。右侧保留的未配记录为 unmatchedRight。invalidAnchor 表示无效锚点。标记 SourceMissing=true 的空候选快照表示 missingSource。工作区名称不存在仍报错。

时间匹配缺少观察信息时为 unknownCoverage。Coverage=true 由调用者确认分析窗口完整可观测，且无合格项时才可解释为 observedEmpty。若候选来源有无效时间，显式覆盖声明保守降为未知。登记表补全另按窗口有效性、来源缺失、原始命中数和覆盖交集计算。空行或未知覆盖不能直接解读为行为无反应。Match 本身不填零。

## 资源保护

展开前计算各桶左右大小乘积之和。Limit 默认 100000，同时限制候选对数和最终输出行数。超限抛出 VizSeek:Limit，不截断、不登记半成品。大单桶可能在时间条件生效前就超过上限，应先按有效键分区或筛选。该限制按行计，不能保证任意宽表的内存占用。尚无大规模性能基准。
