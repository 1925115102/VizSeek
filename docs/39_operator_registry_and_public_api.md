# 39 · Registry 与公共 API

新增 [vizseekwb.operatorRegistry](../extensions/data_workbench/+vizseekwb/operatorRegistry.m)。返回值为 MATLAB struct 的值副本，不访问工作区或实验数据，不执行算子。支持按精确名称或 OP 编号查询。ID 是目录键，execute 仍使用英文 Name。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
catalog = vizseekwb.operatorRegistry();
op = vizseekwb.operatorRegistry("OP06");
mode = op.Modes([op.Modes.Name]=="duration");
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
v = vizseekwb.DataAdapter('cevent',[0 1 1;1 2 2;2 3 3], ...
    struct('SubjectID',4,'TrialID',7));
w.registerOriginal('x',v);
[e,r] = g.execute(op.Name,mode.Name,'x',mode.Example,'derived');
preview = w.preview('derived',2);
```

|字段|使用约定|
|---|---|
|SchemaVersion、ID、Name、Description|当前版本 1，标识 OP01–08，显示说明和执行名称|
|Modes.Name、InputCount、InputTypes|准确模式名，1 或 2 个输入，每个输入对应一组候选类型|
|Modes.Parameters|每个参数的 Name、Type、Required、Allowed、Default、HasDefault、Constraint、Children、RequiredWhen|
|RequiredWhen|非空时按同级 Field 和 Test 检查 Values。in、notIn、present、absent 表示附加必填条件。空规则不等于可任意组合|
|Children|Condition、Expressions、Category、Time 的嵌套字段。逻辑 Args 递归使用同一谓词规范|
|Example、OutputType、Output、Limitations|可执行参数、table 结果、粒度和限制。示例基于上面三行 cevent。双输入另登记 y，registry 使用已切片的 s|

HasDefault=false 时空值不是有效默认参数。可选项无值时应省略。RequiredWhen 只编码简单依赖；区间相对原点、数据覆盖、列存在性、身份和来源链仍需检查 Constraint、Limitations 和真实数据。[testRegistry 与 testRegistryPolicies](../extensions/data_workbench/tests/testCoreReview.m) 校验 ID 查询、全部 34 个模式的参数示例、输入数、执行结果类型和若干条件。未穷举所有可选参数排列。

|ID|名称与模式|实际差异|
|---|---|---|
|01|Select include/exclude/reorder|Columns 可为名称、string 向量或名称 cell|
|02|Filter where|Condition 标量 struct，逻辑 Args 为 cell|
|03|Slice absolute/trial/event/relative|前两者单输入，后两者需事件锚点。派生 table 须有合格事件来源|
|04|Match key/category/temporal/registry|前三者双输入。registry 单输入。Keys 是 N×2 string|
|05|Group by/ungroup|Keys 为列列表。ungroup 使用空 struct|
|06|Mutate 共 13 种|Name 为新列名。Left、Right 为列引用 struct 或常量。map 使用 Keys、Values|
|07|Aggregate summary|Expressions 为非空 cell，内含 16 种 Method 之一。Name 为输出列名|
|08|Sequence previous/next/pair/gap/transition/run|OrderBy 可多列，Match.OrderBy 为单个数值列。SingleScope 与 Slice.SharedScope 名称不同|

## 原接口快照与一致性

- DataAdapter(type,raw,metadata)、DataAdapter.fromLab(sid,variable,api) 保持原样，metadata 与注入 api 可省略。静态 name、checkValue 用于校验。Type、Raw、Data、Metadata、Diagnostics 为只读值。
- VariableWorkspace() 提供 registerOriginal(name,v)、registerDerived(name,v,parents,operator,mode,parameters)、get(name)、has(name)、list()、preview(name,n)、removeDerived(name)、resolve(parents,operator,mode,parameters)。resolve 校验输入引用并获取父快照，不能当作完整参数预检。
- OperationEngine(w) 的 [entry,report] = execute(operator,mode,inputs,parameters,output) 允许单名称、名称 cell 或 string 向量。旧可信回调仍可追加 handler，内置模式不接受外部处理器。工作区输出名与新列 Name 的规则不同。
- entry.Provenance 记录直接父引用，entry.Variable.Metadata.Workbench 承载派生行来源。report.Diagnostics.Handler 为算子诊断，Result 为适配器诊断。Match 使用 LeftRows、RightRows，其他操作多为 InputRows。程序不能把不存在的计数字段补成零。History 不是可回放文件。
- 新增 [vizseekwb.describeError](../extensions/data_workbench/+vizseekwb/describeError.m)，接受 MException 或失败报告，返回 Category、Hint、Identifier、Detail。错误标识未改名。具体失败路径见 [43](43_ui_readiness_report.md)。
