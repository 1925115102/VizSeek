# 48 · 可逆分析会话

[AnalysisSession.m](../extensions/data_workbench/+vizseekwb/AnalysisSession.m) 是薄控制器，持有 Workspace 和 Engine 的句柄。原有 VariableWorkspace、OperationEngine、DataAdapter、Registry 和各算子保持不变。界面依赖公开接口。本轮没有持久化或跨会话回放。

|接口|行为|
|---|---|
|s = vizseekwb.AnalysisSession(w)|绑定已有工作区并创建引擎。省略 w 时为空工作区。可选第二参数为内部可信演示初始化函数，接收工作区和引擎|
|s.list()、s.select(name)|轻量分类清单，或按名称切换 Active、ActiveID 并重置页码|
|[part,n] = s.preview(page,limit)|页码在范围内截取，返回所选行和总行数。可省略参数沿用当前 Page、PageSize|
|[entry,r] = s.execute(op,mode,inputs,p,out)|调用 Engine.execute，成功后自动选择结果并建立导航步骤|
|[back,forward] = s.available()|核对名称与稳定 ID，清理失效导航并返回可用状态|
|cfg = s.undo()、cfg = s.redo()|切换状态，返回关联的已执行请求与输出建议。无有效目标时抛出 VizSeek:Stale|
|cfg = s.revise(historyID)|按成功历史序号核对父 ID，选择第一输入，返回原参数、原输出名及新名称建议|
|s.suggest(base)|名称占用时尝试 _2、_3 等后缀|
|s.deletion(name)、s.remove(name,confirmed)|检查原始保护、依赖和导航引用数。存在导航引用且未确认时抛出 VizSeek:Referenced|
|s.recent(limit)|只组装最新若干条的序号、算子、模式、输出和状态|

## 状态模型

每个成功步骤仅保存 HistoryID 和 Before、After。两个状态各含变量名、工作区 ID、页号和页大小。Path 是步骤编号向量，Cursor 指向已应用部分的尾端。参数和输入输出 ID 引用已有执行记录。既不缓存整表，也不另存成员掩码、窗口注册表或完整历史。选择变量及编辑参数不建立步骤。

```mermaid
flowchart LR
    A[选中输入] --> B[编辑草稿]
    B --> C[Execute]
    C -->|成功| D[登记并选中新结果]
    C -->|失败| B
    D -->|Undo| E[还原输入与上次请求]
    E -->|Redo| D
    E -->|改参数并执行| F[登记新分支]
```

失败的引擎请求追加 failed 记录。执行成功前不修改步骤和游标。撤销不调用 removeDerived，重做不调用 execute。撤销时若仍在查看该结果，记录当前页供重做恢复。用户手工选择其他变量不创建新的撤销节点。未提交的编辑、搜索词、表格滚动距离和当前子标签不属于快照。

## 内存与生命周期

旧分支仍占用工作区，操作历史也会保留原有诊断开销，详见 [41](41_performance_benchmark.md)。导航记录随成功次数线性增长。近期列表限制渲染行数，引用有效性检查仍需遍历当前路径，历史定位仍可能扫描时间序列。尚未验证超长会话延迟。退出窗口会释放该私有会话；没有自动保存或重放。
