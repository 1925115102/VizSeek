# 53 · Mutate 新增列

每个模式都使用 New column 指定 Name，Output name 单独指定新工作区变量。禁止覆盖现有列。默认值来自 registry 示例和当前输入列。建议先核对来源列，默认优先选 Code。显式点击 Execute 后，新增列在结果表末尾。

|模式|原生控件与参数|已有行为|
|---|---|---|
|add、subtract、multiply、divide、ratio|Left、Right 分别选 Number 或 Column|列用 struct('Column','Code') 表示。除法与 ratio 保留零分母置 NaN 的规则|
|duration|Name 与端点说明|要求可见数值 OnsetSec、OffsetSec。已声明的单位须为秒，空单位仍按原引擎处理。非法区间为 NaN|
|abs、log、sqrt|Column 下拉框|log 非正值、sqrt 负数为 NaN|
|constant|Value 数字或文本|标量扩展|
|ifelse|共享条件树和 Then、Else 两个操作数|两支同为文本或同为数值，unknown 为缺失|
|map|Column、Result type、Key / Result 表|源列决定 Keys 类型，Values 类型单独选择。键唯一，未命中为缺失|
|bin|Column、Edges 表|至少两个严格递增边界，最右端包含，范围外为缺失|

映射和边界表可追加行、删除末行、直接编辑单元格。文本键原样输入，不加引号。切换源类型后请核对表格，数字解析失败会禁用执行。策略固定在 [transform.m](../extensions/data_workbench/+vizseekwb/private/transform.m)，注册表没有额外可调的缺失或零分母策略。参数编辑没有表达式求值入口。

```matlab
p = struct('Name','Category','Column','Code','Keys',[1 2],'Values',["one","two"]);
session.execute('Mutate','map','ChildEye',p,'Mapped');
```

![数字到文本映射](ui73a/map.png)

通过 Revise 重新加载映射表、操作数类型和条件树。结果检查沿用分页表、Diagnostics 与 Provenance。详细 Transform 诊断保留于引擎历史，通用表格对嵌套结构只显示摘要。
