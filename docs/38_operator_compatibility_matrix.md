# 38 · 八算子有序兼容矩阵

行是第一步，列是下一步。每次结果均为 DataAdapter 的普通 table 快照。S 表示在通常合法字段、参数和有效工作区来源下可保持分析粒度及语义。C 表示还需检查具体模式、字段、分组或粒度。U 表示当前未支持。I 表示把当前结果直接当成原始时序输入在默认语义下无效，现有实现也拒绝。I 不排除未来定义另一种粒度。

|先执行 ↓ / 后执行 →|01 Select|02 Filter|03 Slice|04 Match|05 Group|06 Mutate|07 Aggregate|08 Sequence|
|---|---|---|---|---|---|---|---|---|
|01 Select|S|S|C|C|C|S|C|C|
|02 Filter|S|S|C|C|S|S|S|C|
|03 Slice|S|S|U|C|S|C|S|C|
|04 Match|S|S|U|C|S|S|S|I|
|05 Group|S|S|C|C|S|S|S|C|
|06 Mutate|S|S|C|C|S|S|S|C|
|07 Aggregate|S|S|I|C|S|S|C|I|
|08 Sequence|S|S|U|C|S|S|S|U|

36 S、21 C、4 U、3 I。分类表示能力范围，不承诺每个子模式、空输入、任意历史路径都可执行。特别是行保持操作不会清除更早的粒度限制。Aggregate → Select → Slice 仍不可执行。

## 逐格实测

[testCoreReview/testOrderedMatrix](../extensions/data_workbench/tests/testCoreReview.m) 每个第一步使用相同的三条分类事件，Code 为 1、2、3，时间为 [0,1)、[1,2)、[2,3)，同一主体及试次。第二步只读第一步快照，每格单独输出。57 个成功格检查列值、父 ID，并针对输出类型核对窗口编号、配对右役、组数、成员来源、增列值或后继值。7 个拒绝格同时检查 VizSeek:Lineage 和输出缺席。覆盖的是代表性实例。

|算子|作为第一步|下一步选择的代表语义|
|---|---|---|
|Select|include 时间与 Code，隐藏身份|投影当前分析键|
|Filter|保留 Code ≥ 2|按当前字段阈值筛行|
|Slice|绝对窗 [0,3)，clip|单窗保留有效事件，不生成样本|
|Match|按 Code 同第二快照 inner|取 Code、L_Code 或 N 对右侧 Code，使用独立前缀|
|Group|按 Code 分三组|对现有键重分组|
|Mutate|Code 加一另存|再追加一个不重名的数值列|
|Aggregate|未分组 countRows 输出 N=3|检查总数或每组数，并核对原始行|
|Sequence|按 onset 的 next|验证分区后继及末项缺失。单例组均无后继|

## 条件与拒绝原因

- Select 移除 Group 键会清空分组。后续聚合须先检查粒度。缺少统计列时仅 countRows 等不依赖该列的请求可用。
- Filter、Group、Mutate 后 Slice 需要可用时间字段、可靠身份、原有行映射；普通表明确声明秒。Group 不自动隔离 Slice 的各个窗口。Filter 前后运行 Sequence 回答不同问题。
- 所有 → Match 都要指定第二输入、条件、复用及列名前缀。Slice 可走单输入 registry。Match、Aggregate 做下一次 Match 仅允许非时间关系。Sequence 保留的当前事件可作为时间分析侧，不能把 Next 列当成未经声明的时间。普通 Key Match 不自动使用 Group 作为连接条件。
- Slice → Mutate 必须区分裁剪前已算的持续时间和裁剪后重算值。Slice → Sequence 必须保持窗口隔离。Sequence 要求明确 Order、主体/试次或合法作用域，Group 键只追加分区。重复时间以输入序打破并列。
- Aggregate → Aggregate 允许汇总二级统计，但组均值的均值是等组权重。Match、Slice 后 Aggregate 统计当前配对或窗口命中，复用行可能重复计入。
- U 包含二次 Slice、Match 或 Sequence 后直接 Slice、二次 Sequence。暂未定义多层嵌套关系。I 包含 Aggregate 后 Slice 或 Sequence、Match 后 Sequence。统计行没有唯一事件时轴，配对行有左右两种角色，需另行定义分析单位。
