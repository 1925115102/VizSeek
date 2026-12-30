# 80 · 第二轮手工试用反馈

开发者试用 Sprint 7.6A 后反馈了两个核心问题。编辑新规则时看不到先前规则的输入框，理解分组结果时需要反复切换视图。本轮保留原有执行流程，只调整工作台中的交互和呈现。

|编号|反馈|处理方式|开发者复核重点|
|---|---|---|---|
|UI-009|新增规则覆盖共享编辑器|每个规则都有独立的列、运算符、取值和操作栏|改第一条后检查第二条|
|UI-010|数值集合需要逐行输入|In list 提供单个可粘贴的数值输入框，显示解析数量与内容|输入负数、小数及连续两个逗号|
|UI-011|Edit Rule 菜单没有解决定位问题|删除菜单，按树顺序直接编辑|Revise 后逐项检查|
|UI-012|不易分辨条件的优先级|着色组标题、缩进、组尾及明确的 AND、OR、NOT|比较包裹单条和包裹整组的区别|
|UI-013|ShareOfAll 含义不明|显示 Proportion，分母标明全部输入行，保留 Records|排除缺失键后核对分母|
|UI-014|复选框看似可以编辑|分组表只读，逻辑值显示 Yes 或 No，保留数值与缺失区别|检查 0、NaN、缺失字符串与 No|
|UI-015|摘要和记录只能二选一|Grouped results 上方为摘要，下方为各组记录，共享同一页|无须选组即可向下查看所有小组|
|UI-016|大数据需要缩小查看范围|关键词、#组号、全部组、折叠和两级翻页|检查查找后能否恢复全组|

## Filter 对照

旧版只有当前选中节点的编辑器。新版在同一滚动区依次呈现规则。两张图用不同条件演示相应交互。

![修改前的共享编辑器](ui76b/before/logic.png)

![修改后同时编辑集合和时长](ui76b/after/inline.png)

[嵌套规则](ui76b/after/nested.png) · [错误列表的反馈](ui76b/after/invalid.png)

## Group 对照

同一份 ChildEye 按 CategoryID 分组。旧界面需要在 [摘要](ui76b/before/group.png) 和 [单组记录](ui76b/before/members.png) 之间切换。现在所有小组默认展开，组内数据可以随记录区向下滚动查看。

![修改后的分组页面](ui76b/after/combined.png)

## 开发者复核单

启动 launchDataWorkbench()，使用默认合成数据。新界面的截图和验证均来自 MATLAB 控件回调，以下试用尚待开发者本人完成。

1. 选 ChildEye，Mutate → duration，使用 Duration。Filter 第一条设为 CategoryID，选择 In list，粘贴 [1, 3, 5]。点 + AND，设第二条 Duration ≥ 0.75。把第一条改成 [1 3]。确认第二条仍为 0.75，执行后应有 6 行。Revise 后检查两条规则。
2. 在第一条规则下点 + OR，比较 Expected Result 的括号。用新分支中的 Remove 删除新增规则，原来的时长条件应保持不变。输入 1,,3，确认 Execute 禁用，修正后再继续。
3. 重选 ChildEye，Group → Group by columns，按 CategoryID 执行。应有 3 组，每组 6 条，各占 1/3。折叠一组，搜索 #3，再按 All groups。切到 Original Order，检查 18 行与原顺序及历史记录。

|任务|通过或失败|不易理解的控件|实际与预期差异|改进建议|
|---|---|---|---|---|
|独立规则与粘贴|||||
|嵌套与修正|||||
|分组导航|||||

[设计细节](81_filter_rule_builder_and_group_presentation.md) · [验证记录](82_sprint7_6b_validation.md)
