# 70 · Provenance 检查与逐层追溯

## 操作方式与证据

在 Operations 选原始或任一保留分支的变量，打开 Provenance。顶部摘要属于所选根变量。蓝色文字显示当前追溯节点、ID、行数、操作和父名。Row 是该节点的 MATLAB 行号，从 1 开始。Aggregate 先选统计列。选择一条关联再按 Follow，Back 返回先前行、指标与页。Step details 打开生成步骤，History → Parameters 可查看实际请求，Diagnostics 查执行情况。仅点 Revise 才进入修改流程。底部 Prev / Next 每页 50 条关联，与外层 Table 翻页独立。

![汇总成员与贡献](ui75/aggregate.png)
![从 Sequence 回到 Slice](ui75/original.png)

实现位于 extensions/data_workbench 下的 launchDataWorkbench.m 中 traceDetails、+vizseekwb/traceInspector.m 中 start、loadRow、show、drill、pop 和 tracePage.m 中 checked、locate、details、effective。查阅当前 workspace 的值，面板只保留定位信息和当前页。没有建立第二套全量来源树。Filter 反查、窗口成员定位可能扫描父集合。页面限制不保证底层查找恒定耗时。History、Data Audit 导航可改变检查目标和搜索条件，不能因此改变分析输入或执行操作。

## 已验证的边界

|节点|读法与约束|
|---|---|
|Original|Source、SourceID、OriginalRow 对应本会话注册表。cevent 和 event 读原秒边界，cont 和 cstream 读 TimeSec。SubjectID、TrialID、Code 只取可用单列。普通表不自动解释为事件。|
|Select / Mutate / Group|行序保持，Group ID 表示分组归属。删除可见列不删除注册原始行。Group 不计算统计量。|
|Filter|用父表稳定索引或唯一成员集合反查，不用时间相等猜测身份。无法唯一确定时停止。被拒绝记录另看 Diagnostics，单侧 ID 不能代表整对。|
|Slice / registry|Event 与 Anchor 分开。WindowID 为本次请求编号，重叠窗口允许同一事件多次出现。Registry 列出仍可定位的 Membership 和可用 Anchor，空窗可只有锚点。原始时间和有效时间分列。|
|Sequence|Current、Previous 或 Next，run 另有首尾。缺邻居不补行号。Current 的原始行不能代表邻居，检查 Neighbor 要跟随相应角色。|
|Match|Left、Right 或右侧集合来自存储的配对索引。未配对侧没有有效行号。多层 Match 需继续 Follow。|
|Aggregate|私有函数 summarizeRows.m 保存 Members.ParentRows 与每个表达式的 Contributes。贡献是当前指标的父行掩码，不等于唯一事件数，也不表示每个上游字段都参与。analysisPage.m 在含 Match 或存在无原始行的成员时直接列父行，避免遗漏右侧独有行。|

### 合成验收

- testProductAcceptance/testChain 走 Select → duration → Filter ≥1 → Group → sum。成员对应 Behavior 1、3、4，合计 3 秒。
- testClippingAndSequence、verifyAcceptance 走 Slice → next → Group → countValid。首窗两个成员贡献为 true、false。Observation 第 2 行原区间 2.5–4.5，第一窗终点 4，第二窗起点 3。沿 Next 能看到复用及锚点。Step details 读取 Offsets，返回后历史、输入与预览不变。
- testJointAttentionJ、verifyAcceptance 走 Match → Filter → Mutate → Aggregate。对聚合成员先显示 Follow parent，继续追到左右记录。testVocabularyK 覆盖右侧独有记录。testCompletion 从显式补全结果追至 Registry 空窗锚点。testMembershipPaging 第三页为第 101 行。
- 未实现跨会话递归重放、字段级依赖图、自动展开全部祖先或已删除数据重建。来源不可用时查看提示，空白、missing、NaN 不能解释为零。聚合上再聚合的贡献须逐层判断。

## 未来事件引用契约（提议）

只传值。最小本地键为会话令牌、SourceID、OriginalRow，附 Source 名称与类型。由宿主另提供经确认的实验、主体、试次、实验室变量名、数据版本及原始行映射。可选字段为 Code、OriginalStart/End、EffectiveStart/End、TimeSec、WindowID、Role 和生成步骤 ID。面板中的身份文本只用于显示，解析使用原表的原生类型。窗口和步骤 ID 只在当前上下文有效。接收端必须重验身份、版本、秒坐标及唯一映射。缺失或多义则拒绝跳转。未实现播放器调用或帧换算。
