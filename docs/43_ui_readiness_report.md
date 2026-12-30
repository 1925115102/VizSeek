# 43 · 独立 MATLAB UI 准备度

**Ready with documented limitations。** 可以开始独立 MATLAB App Designer 窗口设计与受限接入。没有要求先改原 VizSeek 的已知阻断项。本轮没有实现窗口。

## 公开接口验证

|交互需求|现有入口|限制与处理|
|---|---|---|
|变量列表、类型、行数|w.list()、w.has(name)|区分当前 Type 与 Metadata.Workbench.SourceType|
|预览与元数据|w.preview(name,n)、w.get(name)|preview 只截数据行，Metadata 仍可能很大。先列摘要，不自动显示嵌套数组|
|算子和参数|vizseekwb.operatorRegistry()、按名称或编号查询|按 InputCount 与 InputTypes 初筛，再看字段、单位、身份和历史粒度。不要仅据 Type=table 判断|
|执行与结果|[e,r] = g.execute(...)、e.Variable.Data|内置接口不收回调。未知列及命名冲突保留原错误|
|诊断、历史、来源|r.Diagnostics.Handler、g.History、e.Provenance、e.Variable.Metadata.Workbench|按算子及角色展开。历史包含失败项和可能很大的向量|
|删除派生变量|w.removeDerived(name)|原始条目受保护。子项仍引用时返回 VizSeek:Dependent。删除后同名重建有新 ID|

testPublicSurface 与 testAuditRoles 验证目录查询、执行、预览、父 ID、历史、失败不落盘、依赖保护和删除。UI 可按 registry 简单依赖显示控件，但目前没有公开的无副作用 validate 或 canExecute。resolve 只解析名称与参数快照。不要试运行算子来刷新按钮。没有按 ID 获取详情、全依赖图、取消长操作和读取历史分页接口。上述是非阻断改进；不能据此承诺全自动判断适用性。

## 失败处理

```matlab
try
    [entry,report] = g.execute(op.Name,mode.Name,'x',mode.Example,'newResult');
catch err
    userError = vizseekwb.describeError(err);
    diagnosticStack = err.stack;
end
```

也可传 g.History(end) 的失败条目。保留 Detail 与 Identifier，Hint 适于引导排查，不替代原始错误。当前历史只存 ErrorID、Message，调用栈应在 catch 时获取。异常消息可能含本地路径，不能自动外发。

|Category|代表标识或含义|
|---|---|
|input|Missing、Duplicate、Dependent、Original、输入数或过期父引用|
|parameter|Parameters、Columns、Policy、Condition、Mode、部分 MATLAB 属性校验|
|type|Type、Matrix、Table、Precision|
|metadata|Time、Timing、Coverage、Registry、Lineage|
|identity|Identity、ID|
|cardinality|Cardinality|
|limit|Limit|
|internal|未识别的 MATLAB 或第三方异常，保留原标识继续核查|

分类按错误 ID 尽力映射。Time 既可能是缺列也可能是单位冲突。未知 ID 归 internal 不能作为已证实的引擎故障。内置算子验证通过后才登记，错误会追加失败历史。可信自定义回调若自行修改外部状态，工作区无法提供事务回滚。

## 重现与未来回放

History 记录 SequenceNumber、StartedUTC、Request 的 Operator、Mode、Parents、ParentIDs、Parameters、Output、OutputID、Status、Diagnostics 和失败详情。部分参数在执行前会规范化，例如 Match 映射表转换为列式 struct。默认值不一定在 Request 里展开。参数验证前失败的请求可能只留下部分字段。引擎实例的序号不覆盖整个工作区，不记录任意手动登记、删除或回调代码，也不保证源文件和试次定义不变。

未来的最小回放清单可包含版本化 schema、扩展哈希和 MATLAB 版本、受控源快照 ID 与版本、时间和类别契约、按父引用组织的有序步骤、显式有效参数及默认政策、输出身份、关键计数和预期校验值。加载时先核对依赖，再建立新工作区 ID 映射，仅执行已知内置步骤。回调需要单独版本与信任策略。未实现序列化或回放。

## 接入建议

沿用 [04](04_extension_points.md) 与 [07](07_matlab_extension_design.md) 的独立入口。一个窗口持有一个 Workspace 和一个 Engine，首版先用合成数据。输入选择 → 目录筛选 → 参数确认 → 显式执行 → 摘要与诊断 → 按需追溯。不要直接调用 private 函数，不把派生结果写入实验室，不自动补零或猜测身份。小规模功能开发没有阻断项。开放真实实验用途前仍须完成权限、单位、类别域、时间范围、观察覆盖、性能和实际 UI 交互验收。
