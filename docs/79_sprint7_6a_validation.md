# 79 · Sprint 7.6A 验证报告

**117/117 项测试与 8/8 套 UI 回调验证通过。当前版本交回开发者手工复核。**

## 验收范围

MATLAB R2024b，独立合成会话。开发者已经手工试过前一版本并提出问题。本轮新界面由自动化脚本触发控件回调和 exportapp，未进行新一轮真人验收。没有读取参与者数据、写实验室目录或接入主程序。

|检查|修改前|最终验证|
|---|---|---|
|runtests|[114 项](ui76a/baselineTests.csv)|[117 项](ui76a/finalTests.csv)，原 114 项逐名核对，另增 3 项|
|verifySummaries、verifyWorkbenchShell、verifyReversibleWorkspace、verifyEditors|[基线](ui76a/base0.log)|[结果](ui76a/accept0.log)|
|verifyInspection、verifyTemporal、verifyAcceptance|[基线](ui76a/base1.log)|[结果](ui76a/accept1.log)|
|新增 verifyResearcherUI|无|[回调与引擎对照](ui76a/extended.log)|
|SHA-256|[基线](ui76a/base.csv)|[最终](ui76a/final.csv)|

修改前复制整个扩展，逐文件对照基线哈希。备份位于用户 Documents/Codex/viz76a/backup。哈希表覆盖扩展、vis_tool.mlapp 与 VideoPlayerController.m。后两者摘要一致。multi-lib 未改动，未对整个库计算哈希。工作台的 DataAdapter、Workspace、Session、OperationEngine、operatorRegistry 和 private 下的分析函数均不在改动清单。

## 验收证据

- UI-001、002。核对 9 个显示项与原标识。le 阈值 3 显示 Rule 1: CategoryID ≤ 3。verifyEditors 核对带 in、NOT、AND 和 OR 的实际筛选及 Revise。testRules 复核区间、缺失、列表及括号。新回调还验证开闭区间 (1,3] 保留 12 行，恢复后端点与内部 Code 不变。
- UI-003。testNames 覆盖 cstream、普通表原生 Code 与 CategoryID、行为表用户同名列、投影后重建 Code。回调检查行为列与同名用户列可独立选择。verifyAcceptance 和 verifyInspection 复核来源、历史及只读导航。
- UI-004。ChildEye 原 18 行。摘要为三组，每组 6 行，各占 1/3。第 i 组行号为 i、i+3 依次至 18 以内。查看三组后回原顺序，逐值核对原表与 History。再执行 countRows 得 [6,6,6]，两次 Undo 回到原始输入。testPaging 对 103 行双键表验证排除行、102/103 分母、第三页和缺失组。
- UI-005 至 008。verifyResearcherUI 对 ChildEye 的六个模式分别构造独立请求，使用 isequaln 比较完整表，含列名和缺失。前项首行、后项尾行无邻居。增加 CategoryID 分隔后前三行无前项，其余前项类别与当前相同。另验证命名建议、手填名称、冲突拒绝及 Revise。verifyTemporal 覆盖不同主体和试次、排序并列、负间隔、无身份拒绝。testSequence 的 testWindow、testPartition、testSingleRunAndGroupExclusion、testConflictingIdentity 补充边界检查。单一主体的 ChildEye 本身不能证明跨主体隔离。
- verifyWorkbenchShell 复核 8 个算子和 34 个注册模式。verifySummaries 对比 16 种统计方法。其余回归覆盖多输入、Undo、Redo、分支、失败恢复、删除保护和百万行审计。通过相同引擎对照可以确认参数和输出一致，无法单独证明每种科学定义均合适。

### 测试兼容性与发现

保留 114 个原自动化测试及七套验证流程。原来两套 UI 验证把英文显示文字和引擎标识视为相同。此次精确调整模式和分组键断言以读取 ItemsData，Analysis 的已知行为列标题断言改查 CategoryID，其他列继续逐项比对。保留对直接执行输出、复原参数及历史的检查。初轮截图发现 MATLAB 在分组摘要中复用了原表头，改为独立 GroupRecords 表并重新截图。另调整 Sequence 右边距，确保滚动条旁的步数和下拉箭头可见。

[附加分隔示意](ui76a/after/partition.png) 显示在 SubjectID、TrialID 之外按 CategoryID 分隔。首次完整新增回调验证在 DONE 之后出现两条 MATLAB 退出时自动停止计时器的警告。扩展源码未发现显式创建 timer 的调用。对同一验证在返回后执行 drawnow、pause(2)、drawnow 再退出，[复跑日志](ui76a/recheck.log) 通过且未出现该警告。具体计时器来源未确认。

## 每个文件的用途

下列路径相对 extensions/data_workbench。新文件注明“新增”。

|文件|修改理由|
|---|---|
|launchDataWorkbench.m|模式显示名、结果说明、分组本地状态、分页及字段标签|
|+vizseekwb/categoryAliases.m（新增）|根据变量来源和父列传递映射，避免误标普通表|
|+vizseekwb/fieldLabels.m（新增）|按精确字段引用应用名称映射|
|+vizseekwb/ruleText.m（新增）|递归格式化条件和端点|
|+vizseekwb/expectedResult.m（新增）|根据当前草稿生成说明|
|+vizseekwb/groupPage.m（新增）|复用组元数据生成摘要或一页成员|
|+vizseekwb/parameterEditor.m|比较标签、规则路径、上下界、列选择|
|+vizseekwb/summaryEditor.m|分组键和汇总字段显示名|
|+vizseekwb/temporalSchema.m|传递身份、窗口和名称上下文|
|+vizseekwb/temporalEditor.m|六个模式的提问、可选分隔、身份确认、建议名和双侧字段选择|
|+vizseekwb/schematic.m|合成序列边界、配对方向、间隔及连续段示意|
|+vizseekwb/inspectionUI.m|History 对照及 Data Audit 的列显示名|
|+vizseekwb/traceInspector.m|按实际原始来源设置类别表头|
|tests/testResearcherUI.m（新增）|规则、列名冲突与分组分页测试|
|verification/verifyResearcherUI.m（新增）|合成窗口回调、截图和直接执行对照|
|verification/verifyWorkbenchShell.m|显示名与模式 ID 分离后核对注册 ID|
|verification/verifySummaries.m|核对实际键和行为表头|

项目另新增 docs/77、78、79 分别记录试用反馈、设计和验证。docs/ui76a 中 before 与 after 保存真实窗口截图，CSV 保留测试和哈希清单，日志保留各次正式验证的输出。

## 复核及后续决策

将扩展根与 verification 加入 MATLAB 路径，执行 assertSuccess(runtests('tests'))（当前目录为扩展根）。上表各 UI 函数传入独立的输出文件夹，verifyTemporal 另传第二参数 'MABCD'。界面变化见 [77](77_manual_usability_feedback.md)，参数及分母见 [78](78_researcher_oriented_ui_design.md)。

- 复杂的 Match 仍有 Selection、Reuse、Coverage、Cardinality 等技术字段。Slice 的相对秒坐标和观察覆盖需要用户确认。建议下次评审决定是否增加逐项说明。
- Select、Mutate、Aggregate 已使用类别别名和结果说明。多表达式汇总、映射表、权重选择及深层规则仍可能需要纵向滚动。紧凑窗口的长键值或长建议名可能需要悬停查看。未全面测试系统缩放及辅助技术。
- 保留默认输出名和可点击建议，是否对新会话自动使用建议名、是否本地化全部标签，留给开发者评审。固定列 From、To 和 RunLength 不改变。
- 本轮不引入新运算、统计方法、数据整理或主程序接入。下一步为开发者在合成界面的手工复核。
