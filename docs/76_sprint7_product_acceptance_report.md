# 76 · Sprint 7.5 产品验收报告

**Ready for Sprint 8 with documented limitations.**

允许推进独立、只读、先用合成输入的接入原型设计与验证。尚不能批准实验室正式部署或真实事件跳转。没有执行 Sprint 8。依据包括两轮回归、跨层手算用例、回调验证、实际截图、长会话测量，以及对无法从现有接口恢复信息的审查。

## 结论矩阵

|维度|结论|主要证据与限制|
|---|---|---|
|功能|通过合成范围|8 个算子、34 个模式可选。17 个基础模式、14 个时序关系模式及 2 个 Group 和 1 个 Aggregate，16 种统计方法有控件验证。|
|可用性|有条件|真实标准和紧凑窗口可操作。复杂任务需滚动及明确培训。[真人验收单](74_manual_researcher_acceptance_guide.md) 未填写。|
|科学完整性|有条件|分母、重叠、缺失与边界有例证。[逐模式审查](72_scientific_integrity_review.md) 中的实验决策仍由研究者确认。|
|可逆性|通过已测路径|顺序撤销、重做、改参、多输入、错误恢复、分支和删除保护。仅会话内。|
|追溯|有条件|[逐层查看](70_provenance_inspection_and_traceability.md) 可区分成员、贡献、左右角色、邻居和窗口。没有完整字段级递归。|
|诊断|通过已测路径|失败详情、拒绝和未匹配、覆盖和分母可查。单侧行号不能代替配对。|
|Data Audit|通过合成范围|只读导航与百万行精确检查通过，不验证实验元数据真实性。|
|性能|有条件|[测量方法与数据](73_performance_and_memory_acceptance.md) 中百万行混合表全审计约 0.39 秒。未覆盖高扇出压力。|
|内存|有条件|250 个分支保留，分页有效，结果与历史累积。未测进程峰值。|
|历史工作流|部分|[A–K 矩阵](71_historical_workflow_acceptance.md) 中 D、H 的约定示例完整，E 有条件。其余有预处理、定义或范围限制。|
|接入|限原型|[读取路径审查](75_vizseek_integration_readiness.md) 发现整变量与按试次拼接路径不可直接等同。|

## 回归记录

修改前完整复制扩展至本机工作目录 work/sprint75/backup 并校验。SHA-256 清单见 [修改前](ui75/baseline.csv) 和 [最终](ui75/final.csv)。vis_tool.mlapp 与 VideoPlayerController.m 两份摘要逐字相同。清单覆盖这两个文件及完整扩展，未对 multi-lib 作全库哈希。未更改原程序、库、同步、数据访问或分析运算。原始合成值在变换、回退和分支后对照，未发现改写。

|类别|修改前|最终|
|---|---|---|
|MATLAB runtests，含单元、集成和控件构造|[106/106](ui75/baselineTests.csv)|[114/114](ui75/finalTests.csv)，旧测试名称和通过状态全部保留|
|verifySummaries、verifyWorkbenchShell、verifyReversibleWorkspace、verifyEditors|[4/4](ui75/base.log)|[4/4](ui75/post.log)|
|verifyInspection、verifyTemporal 全段 MABCD|[2/2](ui75/base2.log)|[2/2](ui75/post2.log)|
|新增 verifyAcceptance|无|[通过](ui75/post2.log)，真实窗口程序触发回调|
|acceptancePerformance|无|[通过](ui75/perfFinal.log)，独立测量，非速度门槛|
|研究人员手工操作|未开展|待开展|

复核时将扩展根和 verification 加入 R2024b 路径，运行 runtests 指向 tests 目录并 assertSuccess。依次调用表中函数，各传独立截图输出目录，verifyTemporal 第二参数为 'MABCD'。post.log 开头记录当时性能脚本的静态提示，随后修正脚本中被注释遮住的字节赋值，单独重跑全扩展 checkcode 和性能脚本，最终日志 CHECK END 前没有分析器消息。未修改测试所依赖的程序。首轮新增 UI 检查捕获 Step details 目标错误，修复后两次运行通过。

## 可逆性和恢复

AnalysisSession 的对象 ID 校验防止同名替代，remove 和 VariableWorkspace.removeDerived 保护原始与在用父项。testAnalysisSession 的 testRemoval、testExternalReuse、testFailedExecution、testNavigation 以及 verifyReversibleWorkspace 覆盖失效引用、命名冲突和连续导航。Redo 复用保留结果，性能脚本断言恢复后 ID 和历史长度不变。新分支保留旧结果并结束沿旧路径 Redo。检查 History、Diagnostics、Audit 或 Follow 不自动执行。Revise 显式恢复输入、模式和草稿，需另命名并 Execute。没有工作区快照。

|历史参数分类|处理|
|---|---|
|完整恢复|当前编辑器生成且输入仍有效的设置，包括嵌套规则、多统计式、双输入匹配和窗口设置，编辑器序列化比对。|
|显式等价转换|restoreParameters 规范列名、向量方向、表达式列表、标量文本、range 缺省双闭端点，提示转换并保留原请求。testRestoration 五种请求比较数据及 Workbench 元数据，testExternalEditor 实建 range 控件回读。|
|界面无法表示|不能无损回读的外部值类型、布局或嵌套格式，阻止部分草稿继续执行，显示 Unsupported history，查 Parameters。转换并非通用导入器。|
|引擎不支持或无效|错误参数、非法时间单位、失效引用、冲突名称等由校验拒绝。失败详情用于修正，不能当成功结果重做。|

## 缺陷与可用性

- **P0 已处理**。旧汇总检查按单侧原始行展开可能遗漏右侧独有成员、误解来源。含 Match 的结果改按父成员展示，双方另查。testVocabularyK 核对 5 行及右侧单独记录，统计结果未改。
- **P1 已处理**。开发验收时 Step details 捕获初始空名，可能误开最后步骤。改为点击时读取当前节点，实测从 Counts 追到 Clips 可读 Offsets。已知等价历史参数恢复失败已缩小，不能表示的仍显式阻止。
- **P2 已处理**。增加按角色回查、分页、返回和裁剪后重算时长提示。**P2 保留**。紧凑窗口状态行省略、长参数表纵向滚动、来源时间列需横滚。多层条件、双输入 Match 和多表达式需逐项核对。上下两组翻页分别作用于来源和主表。**P3 保留**。长英文技术名及缩写可读性待真人反馈。
- 1440×900 下左侧分类树和搜索定位变量，右侧选择模式、编辑、预览及执行，中部核对结果，下部最近历史。1050×760 下 Undo/Redo、Follow、Execute 仍可见，参数区域压缩。空工作区禁用执行，原始变量禁删，无父行时 Follow 禁用。失败后可查详情、返回修改，分支状态和 Revise 可定位旧步骤。没有测试所有显示缩放、键盘可达性或真人任务耗时。
- 未发现阻塞合成只读原型的未解决 P0/P1。真实试次映射、授权、科学定义及真人验收阻塞正式使用。大规模高扇出和长会话峰值需在部署前另测。

[紧凑窗口](ui75/compact.png) · [Sequence](ui75/sequence.png) · [嵌套 Filter](ui75/nested.png) · [多表达式](ui75/expressions.png) · [Match](ui75/match.png) · [失败](ui75/failure.png) · [分支](ui75/branch.png) · [Audit](ui75/audit.png)。均为 MATLAB 运行时 exportapp 输出。

## 文件变更清单

相对 extensions/data_workbench，三处原文件修改与六个新增文件如下。

|文件|目的|
|---|---|
|launchDataWorkbench.m|接入追溯面板、步骤导航和恢复反馈|
|+vizseekwb/analysisPage.m|避免单侧来源遗漏成员|
|+vizseekwb/temporalEditor.m|提醒裁剪后重新计算时长|
|+vizseekwb/traceInspector.m|新增只读界面与局部导航状态|
|+vizseekwb/tracePage.m|新增按页解析角色和边界|
|+vizseekwb/restoreParameters.m|新增有限等价转换|
|tests/testProductAcceptance.m|新增八项独立断言场景|
|verification/verifyAcceptance.m|新增真实控件链和截图|
|verification/acceptancePerformance.m|新增混合数据和长会话测量|

新增 docs/70–76 七份文档分别记录来源、历史覆盖、科学审查、性能、真人任务、接入和结论。docs/ui75 内的两份哈希表、两份测试表、五份运行日志、测量 CSV 与链接中的十二张 PNG 为验收证据。无其他产品文件改动。
