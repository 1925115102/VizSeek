# 88 · Sprint 7.7A 验证和交付

**结论**。MATLAB R2024b 合成数据验证通过，可进入开发者评审。研究人员尚未人工验收。没有运行历史提取程序，未读取或复制参与者数据，未对接实验室存储，也未开始 Sprint 8。

## 基线与保护

修改前复核 7.6B 文档 80–82，核对上轮清单，备份完整扩展到 `C:/Users/Jingwen Pang/Documents/Codex/viz77a/backup`。最终逐项核验备份与基线哈希一致。可对照 [基线](ui77a/base.csv) 和 [最终清单](ui77a/final.csv)。未修改 multi-lib、原 VizSeek 布局、同步或播放。以下两文件前后 SHA-256 相同。

|文件|SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

## 自动化与 UI 回调分开计

- [修改前 121/121](ui77a/baseTests.csv)，[修改后 128/128](ui77a/postTests.csv)。按测试名和状态比对，原测试无缺失，增加 7 项。checkcode 最初报告基准脚本 W 只被 whos 字符串使用，增加实际窗口数断言后复查无诊断。
- 修改前的现有 UI 套件记录在 [base0](ui77a/base0.log)、[base1](ui77a/base1.log)、[base2](ui77a/base2.log)。修改后 [post0](ui77a/post0.log) 包含自动化及 verifySummaries 的 16 种描述统计直接对照、恢复和失败原子性。并行执行时 verifyWorkbenchShell:79 的预览宽度断言曾失败，未改脚本或放宽标准。[重跑](ui77a/retry.log) 通过 8 个算子、34 模式、缩放、独立关闭、verifyReversibleWorkspace、verifyEditors。首次失败根因未确认，窗口布局时序仍需关注。
- [post1](ui77a/post1.log) 覆盖 verifyInspection、verifyTemporal 的 MABCD 和 verifyAcceptance。含 14 个时序与匹配模式直接对照、双侧来源和失败恢复。[post2](ui77a/post2.log) 覆盖 verifyResearcherUI、verifyInteraction 的规则、别名、分组和分页。
- [新增回调记录](ui77a/ui5.log) 由 verifyAlignment 在实际 uifigure 上设置控件、调用回调并 exportapp。核对非法列表、7 窗和 6 个依赖项、区间裁剪、40 点样本、时间轴图元、无效窗、Undo、同名失败后 Redo、Revise、切换分支及 History。调试中修复了空源跨试次拒绝、坐标轴重置导致的测试标记丢失、旧 Revise 入口与分支选择回调。查看 [6 张运行截图](86_multivariable_alignment_interface.md)。
- **仍需人工验收**。回调与截图不能证明实际键鼠易用性、所有屏幕比例、真实设备时间或跨实验类别一致性。现阶段仅合成演示，未验证历史输出数值等价。

## A–E 验证映射

|工作流|testAlignment.m 中的断言|
|---|---|
|A 四类数据|testDirectSlice 在同一会话直接执行 Filter 与五次 Slice，对照 WindowID、源行、裁剪、请求边界、零点和相对坐标。testPolicies 检验五种策略、EVENT 基准、原区间及 offset 定窗。|
|B 命名中心|ParentNaming 加双侧 gaze、inhand、类别点、ObjectSize。以 onset 前 2 后 3 秒生成窗口，检查原时间、NaN 和相对时间。|
|C 身份、覆盖|testIdentityCoverage 遍历各窗各源，核对键、试次边界、无效窗、部分、未知及不可用。testInvalidScope 拒绝缺 Trial 和矛盾边界。testEmptyAndPaging 验证无匹配类别、覆盖冲突和第 101 行。|
|D 重叠|testOverlapAndLineage 保留同时间不同原始行，Uses 为 2、3、3。筛选后的第 6 窗可追溯到基准第 7 行，Group 保留表。|
|E 可逆|testReversible 对照结果 ID、历史长度、原始快照、分支参数和同名失败后的重做路径。|

## 性能实测

[最终测量](ui77a/finalperf.csv) 和 [日志](ui77a/postbench.log)。`verification/alignmentPerformance.m` 先暖机，再分别执行一次。每档有一个 EVENT 基准、CEVENT 和两条 1 kHz 合成流 CONT、CSTREAM，使用 5 秒重叠请求。时间单位为秒，最后一列为毫秒。表中 MB 按 10⁶ bytes。

|窗数|每条流行数|成员数|构窗|提取|相对时间|执行总计|窗口和成员 MB|谱系 MB|取页 ms|
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|25|10,000|232,391|0.03884|0.05115|0.00122|0.10075|7.71|5.82|1.368|
|100|100,000|992,608|0.01186|0.16541|0.00543|0.19472|32.86|24.82|0.895|
|300|500,000|2,994,232|0.00902|0.87992|0.01647|0.91423|99.06|74.87|0.776|

构窗含基准验证和空探针。提取含各源 Slice 复核、索引和覆盖。总时间还含封装和提交。取页是中间窗口第一批 50 行的十次中位数，不含 UI 排版和绘图。whos 分别估计窗口表加成员结构，以及请求、Workbench 映射、源行、窗口、裁剪和复用索引。两项重叠，不能相加，未测进程峰值或图形内存。首档暖机残留及并行负载会影响时间，不据此推算生产吞吐量。

逐窗扫描源行，不构造完整笛卡尔表。K 个窗、D 个依赖、各源行数 Nⱼ，核心扫描约 O(K ΣNⱼ + (D+1) K²)。保存的成员数随重叠增大，Slice 中间表也消耗内存。长会话多分支、密集窗和超大多通道流仍需评估。图形仅每源前 50 行。

另用修改前备份和最终代码补跑旧性能程序，此项在实现后回放。acceptancePerformance 见 [备份](ui77a/basePerformance.csv)、[最终](ui77a/postPerformance.csv)。benchmarkWorkbench 首轮备份触发 [资源保护](ui77a/baseBench.csv)，保留原阈值重新运行，[备份重跑](ui77a/baseBenchRetry.csv) 和 [最终](ui77a/postBench.csv) 各 48 个案例状态为 ok。

## 变更清单

均相对 `extensions/data_workbench`。没有增加依赖工具箱。

- 修改 `launchDataWorkbench.m`、`+vizseekwb/inspectionUI.m`、`OperationEngine.m`、`tracePage.m`、`private/runOperator.m`、`private/sliceRows.m`。除入口外均在 +vizseekwb 包内。
- 新增包内 `private/alignEvents.m`、`alignedPage.m`、`alignmentDemo.m`、`alignmentUI.m`、`alignmentPlot.m`。
- 新增 `tests/testAlignment.m`、`verification/verifyAlignment.m`、`verification/alignmentPerformance.m`。文档为 83–88 和 `docs/ui77a` 证据目录。

## 复现与评审

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root,fullfile(root,'verification'))
r = runtests(fullfile(root,'tests'));
assertSuccess(r)
out = tempname;
mkdir(out)
verifyAlignment(out)
alignmentPerformance(fullfile(out,'alignment.csv'));
```

建议开发者首先审查 Trial 与覆盖声明的绑定、端点规则和来源链，再决定是否引入可注册的成员级投影及更大规模索引。历史差异见 [83](83_historical_multi_measure_workflow_review.md)，架构与契约见 [84](84_event_based_alignment_architecture.md)、[85](85_shared_window_and_aligned_data_schema.md)，未来统计设计见 [87](87_alignment_scientific_integrity.md)。
