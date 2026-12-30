# 62 · Match

选择第一输入作为左表，第二输入作为右表。右侧向下滚动依次配置身份与键、类别、时间、候选和输出。key 必须有 Keys，category 必须有 Category，temporal 必须有 Time。其他条件可以组合，按引擎取交集。registry 只接收一个带 Slice 来源的输入和空 struct()，返回所有请求窗。

## 键、类别和身份

Keys 每行对应一个左列和右列，允许异名和复合键。MissingKey 可选 exclude、equal、error。SubjectID 的保护不因投影消失。非时间连接可跨 Trial，时间连接必须满足 Subject、Trial 和适用的 Window 隔离。同窗登记表须同源。SingleScope 只能显式确认确有依据的缺失范围，不能消除已知冲突。详见 [matchCandidates](../extensions/data_workbench/+vizseekwb/private/matchCandidates.m)。

Category.Left、Right 分别选择源列。same 和 different 检查关系，mapped 要求 Map.Left / Map.Right 成对向量，target 保留 Target / Other 分类。Missing 与 Unmapped 可选 exclude、error，label 仅供 target。相同数字不保证科学类别一致，需研究者核对映射。映射类型取创建时的列类型，更换列域后应取消再重新启用 Map 并填入对应关系。

## Time 的方向

Left 为 [a,b)，Right 为 [x,y)。点记录用单一时间字段。单位固定为秒。仅在引擎允许时使用点记录。关系定义直接来自 [matchConditions](../extensions/data_workbench/+vizseekwb/private/matchConditions.m)。

|Relation|条件|
|---|---|
|overlap|a < y 且 b > x，端点接触不算重叠|
|contains|a ≤ x 且 b ≥ y|
|containedBy|x ≤ a 且 y ≥ b|
|coversOnset|x ≤ a < y|
|coversOffset|x < b ≤ y|
|startsWithin|a ≤ x < b|
|endsWithin|a < y ≤ b|
|before|y ≤ a，右事件在前|
|after|x ≥ b，右事件在后|
|relative|Reference 为左 start 或 end，右起点 x 落入该参考加 Offsets 的左闭右开区间|

## 候选、复用与输出

[matchSelect](../extensions/data_workbench/+vizseekwb/private/matchSelect.m) 按左输入顺序处理。all 保留全部，first / last 分别按右侧数值 OrderBy 升序或降序取首条，topK 升序取前 K，nearest 最小化起点绝对距离，maxOverlap 最大化区间交集长度。并列按右输入行号。allow 可重复使用，exclusive 自动声明 Assignment=leftInput，使用贪心分配，不保证全局最优。

Join 支持 inner、left、right、full、semi、anti。Cardinality 在筛选合格候选后、排名之前检查 oneToOne、oneToMany、manyToOne、manyToMany。Violation 选择 error 或 report。Limit 默认 100000，约束候选扩展和输出行数，编辑时不生成候选。Prefixes 或 LeftNames / RightNames 可定义输出名，后者需为该侧全部输出列逐列命名。

## 检查

![双侧来源](ui73c/match.png)

Analysis → Match links 显示左、右输入行与各自来源行。semi / anti 使用 RightSet。聚合来源及右侧集合每项最多预览 12 个 ID，完整记录留在元数据。Anchors 包含未出现在内连接结果中的左行以及合格数、选中数、排名和复用拒绝数。上方摘要可滚动查看扩张率、重复键、冲突、无效时间、复用及基数警告。

Coverage 为用户明确提供的逻辑标记，可为标量或逐左行向量。没有充分观察证据时，不能将未命中视为零响应。registry 左连接的 observedEmpty 还要求对应窗完整覆盖且 Selected 为零。unknownCoverage、missingSource、invalidAnchor、rejected 有不同含义，见 [matchRows](../extensions/data_workbench/+vizseekwb/private/matchRows.m)。
