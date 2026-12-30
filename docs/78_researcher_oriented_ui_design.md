# 78 · 研究者界面设计与实现

所有路径相对 extensions/data_workbench。工作流保持 Execute → Inspect → Refine → Continue。界面文案延续现有英文。执行前的 Expected Result 只读草稿、字段名、身份信息及已有分组摘要。Command Preview 保留引擎参数。Schematic 只有合成示意。执行后的 Table、Analysis、Diagnostics、History 与 Provenance 用于检查实际结果。

## Filter

+vizseekwb/parameterEditor.m 中 choice 用 Items 展示标签，ItemsData 与 Value 留原标识。这个条件编辑器也用于 Mutate ifelse。ruleText.m 递归遍历原 Args，显示各分支的括号和顺序。visit 的路径与内部索引仍一一对应。改值刷新菜单和预览，切换选中节点本身不执行分析。

|Value|Items|
|---|---|
|eq|= Equal to|
|ne|≠ Not equal to|
|gt|> Greater than|
|ge|≥ Greater than or equal to|
|lt|< Less than|
|le|≤ Less than or equal to|
|in|In list|
|range|Between|
|ismissing|Is missing|

private/predicate.m 的 range 在未提供 Inclusive 时取 [true true]。对每端各自判断严格不等或允许相等。例子为 1 < CategoryID ≤ 3，对应 [false true]。相等的上下界仅在两端都闭合时可命中。下界大于上界会被编辑器拦截。缺值用 [Enter value]，无效数值列表会显示 Incomplete。已有数值默认值（包括 0）与合法空字符串仍按真实值显示。private/runOperator.m 仅保留 mask 等于 1 的行。

## CategoryID 的边界

- DataAdapter.m 中 cevent 与 cstream 的类别列为 Code。categoryAliases.m 按工作区父项与 ID 追踪列来源，fieldLabels.m 仅对字段名精确匹配。不会在自由文本、值、输出列名或导入的普通表中全局替换。Select 丢弃后重新创建的 Code 保持原名。Aggregate 只传递分组键的映射。
- 若用户已经建立 CategoryID，原始行为字段显示 CategoryID (behavior)，若仍冲突继续加星号。Match 默认前缀对应 L_CategoryID、R_CategoryID，自定义完整输出名按用户命名显示。Sequence 生成的新字段保留实际名称。
- Table、Group、Analysis 的列头与 Select、Filter、Mutate、Aggregate 的选择器采用映射。下拉列表与多选列表将显示和内部值分离。temporalEditor.m 对 Slice、Sequence、Match 中的字段单元格按左右输入分别转换，提交时逆映射。数值映射表、秒数、命名框不做字段替换。
- Metadata 和 Diagnostics 附上名称对照，History 概览说明可用首输入的名称映射，Audit 的 Columns 和数据预览按显示名展示。Provenance 从来源记录类型判断类别列，混合来源保留区分。技术命令、History Parameters、诊断原文、部分 Analysis 说明保留 Code，便于精确核对旧请求。Revise 仍使用原参数。
- 原表和历史不迁移。显示映射不能证明不同变量的类别字典相同。跨输入比较前仍须检查类别定义。

## Group

private/partitionRows.m 以组合键首次出现顺序编号，缺失策略 include 分组、exclude 标为 ID 0、error 拒绝执行。Group 不移动行。launchDataWorkbench.m 中执行 by 成功后展示 Group Summary。再次选择已有变量时可从 Original Order 切换。

|视图|用途|
|---|---|
|Original Order|使用 session.preview 的原有分页，展示存储顺序|
|Group Summary|groupPage.m 复用 analysisPage 和 Group.First、Sizes，返回每组的键、ID、记录数、MissingKey 与 ShareOfAll。分母为全部存储行数，含排除行，存在排除时各组之和可小于 1|
|Grouped View|选择 Group ID，显示键值、组大小、StoredRow 和该组原记录。存在排除行时输入 0 查看它们。StoredRow 是当前分组表中的行号，多阶段原始来源仍查 Provenance|

后两个视图独立以 50 行分页。按组查找分块扫描已有 ID，每块最多 8192 项，不缓存整张重排表。靠后的页面可能重扫前段。切换只改变本地页码和控件，不调用 execute，不增加历史或 Undo 状态。使用单独的 GroupRecords 表，避免 R2024b 切换不同列结构后继续显示上一个表头。

## Sequence

依据 private/sequenceOrder.m 和 sequenceRows.m。排序方式为输入行序、起点、终点、时间戳或指定列。缺失排序值靠后，相同值以输入位置决定顺序。实际支持的时间字段和单位由引擎校验。选中的时间顺序不会重新写入输入。

|模式|界面与结果|示意|
|---|---|---|
|previous|Previous event，每行取向前指定步数的字段，序列开头无邻居处为缺失|[前项](ui76a/after/previous.png)|
|next|Next event，向后取值，末尾无邻居处为缺失|[后项](ui76a/after/next.png)|
|pair|Adjacent event pairs，按每对保留当前行并附后项字段|[配对](ui76a/after/pair.png)|
|gap|Time gap between events，下一指定时间减当前指定时间。按起点排序时下一起点减当前终点的负值表示重叠。其他组合只解释为有符号差|[间隔](ui76a/after/gap.png)|
|transition|Category transitions，每对写入 From、To，可排除相同类别或按缺失策略处理|[转移](ui76a/after/transition.png)|
|run|Consecutive runs，每行标记 RunID、RunPosition、RunLength。MaxGap 限制下一起点与当前终点之差，长度为记录数|[连续段](ui76a/after/run.png)|

Keep sequences separate by 标明 SubjectID、TrialID 和适用的 WindowID，包含已有身份上下文。实际执行还会核对身份一致性与缺失。已有 Group 键自动参与，ID 0 的行不参加配对。Partition 只增加边界。例子为 1、2、3、1，第四项通常回看第 3 行，额外按 CategoryID 分隔则回看第 1 行。

SingleScope 只用于确知缺少的身份对应单一范围。缺少身份时默认展开 Advanced settings。声明不能绕过已知身份、冲突或已知多试次。按试次 Slice 可用注册表试次行提供边界。可见提示基于元数据，不扫描记录验证研究假设。

Use name 按字段和步数提供 PreviousCategoryID、NextOffsetSec 等名称，标准间隔建议 GapSec，其他差值建议 DifferenceSec。冲突建议加唯一后缀。仅按钮会替换当前草稿，用户可以逐个修改。保留历史 Neighbor、Gap 和注册默认值，避免旧流程或下游列引用失效。From、To、RunLength 等由引擎固定，不提供虚假的重命名控件。
