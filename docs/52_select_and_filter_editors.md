# 52 · Select 与 Filter

## Select

[projection](../extensions/data_workbench/+vizseekwb/parameterEditor.m) 使用 Available 与第二列列表。选中后用 Add 或 Drop 移动，Up 和 Down 调整顺序。include 按列表顺序输出，exclude 从原列中排除列表项，reorder 要求列齐全。include 与 reorder 初始全选，exclude 预选最后一列。列表不可为空。

例如 p.Columns = ["OnsetSec","OffsetSec","Code"]。只投影可见表列。原始身份与行映射由 [runOperator](../extensions/data_workbench/+vizseekwb/private/runOperator.m) 的 Workbench.Context 和 RowIDs 保存。隐藏的受保护列仍可能触发新增列名冲突。

![列投影](ui73a/select.png)

## Filter / where

在 Edit rule 下拉框选择编号路径。+ AND 或 + OR 把当前节点与新叶子组合并选中新叶子。NOT 包裹当前节点。在组合节点可切换 and/or、追加子项或移除 NOT。Remove 删除当前子树，仅余一项则提升该项。删除根或唯一子项会恢复默认叶子。改变比较类型会重置该叶子的值。

- 数字或逻辑列允许 eq、ne、lt、le、gt、ge、range、in、ismissing。字符串列限制到 eq、ne、in、ismissing。逻辑列按引擎数值规则输入 0 或 1。
- range 两端用独立 Inclusive 控制，默认均包含。in 每行一个值。ismissing 无 Value。数字表格只接受有限数，不执行表达式。
- condition、insertNode 与 normalize 生成 Condition.Op、Column、Value、Inclusive 或 Args。编号仅用于编辑，实际树按 Args 顺序保存。预览括号表示嵌套。下例可直接传给已有 session。

```matlab
a = struct('Column','Duration','Op','ge','Value',0.5);
b = struct('Column','Code','Op','in','Value',[1 2]);
p = struct('Condition',struct('Op','and','Args',{{a,b}}));
session.execute('Filter','where','Timed',p,'Kept');
```

[predicate.m](../extensions/data_workbench/+vizseekwb/private/predicate.m) 采用三值逻辑，缺失比较产生 unknown，NOT 不会将其变成 true。仅 true 行保留。完成后查看状态区和 Diagnostics 的 TrueRows、FalseRows、UnknownRows。Provenance 可复查条件。

![嵌套条件](ui73a/nested.png)
