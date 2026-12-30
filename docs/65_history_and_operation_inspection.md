# 65 · History 与执行检查

在项目根目录运行 `addpath(fullfile(pwd,'extensions','data_workbench')); launchDataWorkbench`。从 Operations 的最近记录选择一行再点 Inspect step，或直接打开 History。Latest execution 会清除筛选并定位到末页。按 Operator、Mode、输入或输出名、执行状态筛选。文本采用不区分大小写的子串匹配，多个条件同时满足。每页 20 步，按执行顺序从早到晚排列，向右滚动可读 UTC 开始时间、秒数及摘要。

![检查两条 Filter 分支](ui74/branch.png)

## 执行事实与导航状态

Execution 列使用 OperationEngine.History.Status。State 由 AnalysisSession.recent 在显示时给出。Active 是当前选中变量，Saved 属于当前路径，Undone 属于尚可重做的路径，Branch 属于之前分支，Demo 是演示初始化，Deleted 代表原 ID 已不可用。Failed 不创建成功检查点。状态可能随选择改变。Undo 和 Redo 都不删除执行记录。

Overview 显示输入输出 ID 与可用性。Parameters 读取保存的 Request.Parameters，用字段、类型、维度或向量值描述实际参数。并非可执行脚本。未显式传入的引擎默认值不追加到请求。Metrics 读处理器诊断，Records 使用现有索引。Inspect input 或 Inspect output 在 Data Audit 打开独立只读检查，Generating step 按结果 ID 回到历史。Revise 才会通过 AnalysisSession.revise 选择原父变量，切回编辑器并建议新名字。删除结果后若父输入仍有效，仍可明确选择 Revise；不会自动重建已删除结果或按同名新结果替代。

## 接口

路径相对 extensions/data_workbench/+vizseekwb。

|函数|用途|
|---|---|
|[historyPage](../extensions/data_workbench/+vizseekwb/historyPage.m)(s,filter,page,times)|返回 rows、more。filter 是四元素 string 行向量，依次为操作、模式、变量和执行状态。times 可省略|
|[operationDetail](../extensions/data_workbench/+vizseekwb/operationDetail.m)(s,id)|按执行编号获得可用性、说明、诊断和记录页选项|
|parameterText(value)|只在查看所选步骤参数时格式化。大型显式映射或边界列表可能需要较长文本|
|inspectionUI(nav,histTab,auditTab,s,revise)|界面内部构造器，返回 open、refresh、time 回调|

无筛选时直接从目标页起始序号读取。筛选时扫描标量字段直到找到目标页和下一条，稀有条件可能遍历全部历史。只构造当前页表格。导航状态仍需读取步骤 ID 向量。计时由启动器在显式 session.execute 前后采集，含工作区注册和会话导航，不含重绘。预置演示或未测量步骤显示 Unavailable。时间不会写入引擎或跨会话保存。
