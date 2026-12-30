# 63 · 交互覆盖矩阵

注册表 8 个算子、34 个模式。每行指代表性 UI 回调验证。模式覆盖不等同于所有参数组合、真实数据或物理键鼠测试。新增 14 模式均比较直接引擎结果、配置预览往返、来源、Undo、Redo、Revise、新分支和重复输出拦截。registry 的唯一配置是选择输入。

|算子|注册模式|编辑器|验证|
|---|---|---|---|
|OP01 Select|include|已接入|verifyEditors 通过|
|OP01 Select|exclude|已接入|verifyEditors 通过|
|OP01 Select|reorder|已接入|verifyEditors 通过|
|OP02 Filter|where|已接入|verifyEditors 通过|
|OP03 Slice|absolute|已接入|verifyTemporal 通过|
|OP03 Slice|trial|已接入|verifyTemporal 通过|
|OP03 Slice|event|已接入|verifyTemporal 通过|
|OP03 Slice|relative|已接入|verifyTemporal 通过|
|OP04 Match|key|已接入|verifyTemporal 通过|
|OP04 Match|category|已接入|verifyTemporal 通过|
|OP04 Match|temporal|已接入|verifyTemporal 通过|
|OP04 Match|registry|已接入|verifyTemporal 通过|
|OP05 Group|by|已接入|verifySummaries 通过|
|OP05 Group|ungroup|已接入|verifySummaries 通过|
|OP06 Mutate|add|已接入|verifyEditors 通过|
|OP06 Mutate|subtract|已接入|verifyEditors 通过|
|OP06 Mutate|multiply|已接入|verifyEditors 通过|
|OP06 Mutate|divide|已接入|verifyEditors 通过|
|OP06 Mutate|ratio|已接入|verifyEditors 通过|
|OP06 Mutate|duration|已接入|verifyEditors 通过|
|OP06 Mutate|abs|已接入|verifyEditors 通过|
|OP06 Mutate|log|已接入|verifyEditors 通过|
|OP06 Mutate|sqrt|已接入|verifyEditors 通过|
|OP06 Mutate|constant|已接入|verifyEditors 通过|
|OP06 Mutate|ifelse|已接入|verifyEditors 通过|
|OP06 Mutate|map|已接入|verifyEditors 通过|
|OP06 Mutate|bin|已接入|verifyEditors 通过|
|OP07 Aggregate|summary|已接入|verifySummaries 通过|
|OP08 Sequence|previous|已接入|verifyTemporal 通过|
|OP08 Sequence|next|已接入|verifyTemporal 通过|
|OP08 Sequence|pair|已接入|verifyTemporal 通过|
|OP08 Sequence|gap|已接入|verifyTemporal 通过|
|OP08 Sequence|transition|已接入|verifyTemporal 通过|
|OP08 Sequence|run|已接入|verifyTemporal 通过|

verifyWorkbenchShell 另遍历全部模式和导航。verifyReversibleWorkspace 验证历史、原始数据保护、空输入及百万行分页。旧套件的覆盖范围见 [54](54_sprint7_3a_validation.md) 和 [58](58_sprint7_3b_validation.md)。本期日志见 [64](64_sprint7_3c_validation.md)。
