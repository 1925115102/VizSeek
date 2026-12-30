# 81 · Filter 条件树与 Group 组合页面

实现路径相对 extensions/data_workbench。沿用原生 MATLAB 控件、已有操作注册表和操作引擎。没有引入新的数据类型、算子或统计方法。

## Filter 与条件编辑器

旧版 +vizseekwb/parameterEditor.m 的 condition、visit 和 go 用路径列表和 focus 决定共享面板显示哪个节点。现在 renderNode 递归构建内联控件。界面中使用按遍历顺序编号的 Group 和 Rule，编号随增删重新生成，不写入历史。缩进在四层后保持固定宽度，组首和组尾编号继续区分更深的层次。编辑范围超过右栏时可纵向滚动。

- 叶节点有独立的列和比较选择器。按实际条件显示标量、上下界和包含端点、数值列表、字符串列表或 Is missing。值变化通过当前路径替换一个叶节点，其余兄弟不变。
- 在一条规则上点 + AND 或 + OR，原位置变成二元组，原规则成为第一项，新规则为第二项。组头的 + Rule 只向该组末尾追加。组尾的 + AND、+ OR、NOT 作用于整组。组头下拉可直接改 AND / OR。NOT 只有一个子节点，Undo NOT 移除该层。
- Remove 删除对应叶及仅包裹它的 NOT。若父组只剩一项，用该项替代该组，保留其他嵌套和原顺序。只有一条根规则时给出 Reset，以保持合法的非空草稿。复杂结构用完整括号预览。
- 结构变化重建面板。列、类型等变化沿用旧编辑器的兼容性处理。每次提交控件变化都刷新 Expected Result 与 Command Preview。输入错误时不沿用上一次可执行请求。编辑不创建工作区条目，只有 Execute 调用引擎。
- Filter 和 Mutate ifelse 共用同一条件编辑器。序列化仍使用 Op、Args、Column、Value、Inclusive。历史里的 Code、原数组和树结构按原契约恢复。原来的 Edit Rule 下拉已删除。

## In list

+vizseekwb/numberList.m 只解析完整数字字面量。允许成对方括号、逗号和空白分隔，支持正负号、小数、科学计数法。可粘贴列表后按 Enter 或移开焦点提交。界面提示数量，Expected Result 展示解析后的成员，Command Preview 反映实际参数。

|输入|结果|
|---|---|
|[1, 3, 5]、[1 3 5]、1, 3, 5、1 3 5|同一个数值行向量|
|[-2, .5 1e-2 0 0]|按顺序保留 −2、0.5、0.01 和两个 0|
|空列表、1,,3、[1 2、1:3、NaN、Inf、函数或表达式|拒绝并显示原因，禁止执行|

解析先验证语法再用 str2double。非有限值、非零数下溢为零、超出整数列范围或逻辑列的非 0/1 输入均拒绝。一般数值列沿用 MATLAB double 精度。不会计算用户输入的表达式。旧历史的已保存数值向量未编辑时直接回读，避免经显示文本往返转换。字符串成员仍逐项输入，带空格的字符串不会被分割。行为类别使用原数字 CategoryID。private/vectorValue.m 和 readColumn.m 支持的 Filter 列为实数、逻辑和 string，原生 MATLAB categorical 仍可用于 Group，未为 Filter 新增隐式类型转换。

## Group

launchDataWorkbench.m 将 Grouped results 与 Original Order 分开。前者由 +vizseekwb/groupInspector.m 在当前 Table 标签内构建，摘要与各组的可折叠成员同时存在。保留 Records 表示组内记录条数，与 Analysis 中的 Records 一致，避免与其他统计计数混淆。

- 摘要通过 groupPage.m 使用已有 Group.First、Sizes、Keys、ID 和 Missing 策略。Proportion = 该组记录数 / 输入表全部记录数，始终包含排除行。搜索、切页和折叠不会改变分母。内部 ShareOfAll 保留，显示投影改为 Proportion，冲突时给辅助列加唯一后缀。
- MissingKey 指该组至少一个分组键缺失。include 允许缺失组，exclude 下被排除的行可从第一页或 #0 查看，不参与分组摘要。error 仍由引擎拒绝。StoredRow 是当前输入表行号，原始来源另看 Provenance。
- groupDisplay.m 只转换正在显示的小页。逻辑真与假分别为 Yes 与 No，数值 0 保持 0，数值缺失显示 NaN。字符串或类别缺失显示 [missing]，空字符串显示双引号，单元格中的空数组显示 []。应用只读表格。工作区、分组键、贡献掩码均保持原类型。标签和搜索单独处理 NaN，避免数值转字符串时产生空标题。
- 每页最多 4 组，第一页可另有一个排除区。每组最多取 50 行。小数据默认全部展开，记录区能独立滚动，屏幕不足时无需切换下拉即可向下看其余组。点组头单独折叠或打开。Collapse all / Expand all 改变当前页和后续页默认展开状态，不在后台创建其他页的控件。单组展开状态及成员页码仅在当前组页保留。
- 上方输入框支持按键值片段查找，不区分大小写。#3 精确定位组号 3，All groups 清空搜索。搜索按 2048 组一块读取键代表行，保留匹配组号。空搜索直接按页构造索引。成员查询每块至多检查 8192 个存储分组 ID，取满一页即停止。靠后的记录页可能重扫前段。界面开销取决于本页展开组数与表宽，查找并非恒定时间。
- 视图操作不调用 execute，不新增历史、变量或撤销点。Sequence 若继承了 Group，结果仍默认显示组合页。检查完整逐行输出时切换 Original Order。

## 其他结果表

Analysis 的 ParentContributes、Undefined 等字段、Provenance 的 Contributes 及一些诊断布尔列也可能渲染为原生只读复选框。本轮仅在组合分组的摘要和成员页改用文本，保留其他表的逻辑数据契约。原顺序预览也继续使用原表类型。是否在这些位置全面引入显示投影留待开发者确认。

[反馈与试用步骤](80_manual_usability_feedback_round2.md) · [验证与限制](82_sprint7_6b_validation.md)
