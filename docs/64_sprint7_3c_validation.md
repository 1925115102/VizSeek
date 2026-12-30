# 64 · Sprint 7.3C 验证

Windows MATLAB R2024b Update 10，仅使用合成数据。扩展改动前完整备份并逐文件核对。源文件审计与理由见 [59](59_temporal_editor_architecture.md)。

## 自动化与 UI 分开计数

- [基线记录](ui73c/baseline.log) 与 [基线明细](ui73c/baseline.csv) 记录修改前 96 项及四套 UI 验证。
- [最终明细](ui73c/tests.csv) 共 99 项通过。原 96 项不变。新增 [testTemporalInspection](../extensions/data_workbench/tests/testTemporalInspection.m) 的窗口第二页、复用角色和前项来源三项测试。
- [原四套复测](ui73c/regression.log) 包含 verifySummaries、verifyWorkbenchShell、verifyReversibleWorkspace、verifyEditors。shell 验证更新了原先对 Sequence 禁用的预期，单独验证了新增坐标轴。checkcode 有两处 numel 与 isscalar 的性能建议。
- [新 UI 记录](ui73c/temporal.log) 来自 [verifyTemporal](../extensions/data_workbench/verification/verifyTemporal.m)。按注册表示例独立构造引擎请求，改变代表参数，比较全部合成输出表及角色索引。逐模式拒绝重名后检查 Redo，实际引擎失败另测缺身份、毫秒单位和候选上限。没有为每个模式分别穷举引擎错误。
- 原生窗口使用设置控件值并触发回调的方式，截图由 exportapp 生成。人工复核运行截图，未做物理鼠标键盘操作。早期运行曾出现图标题名称遮蔽、Row 表头冲突、双输入诊断字段不匹配和批量退出时计时器报错。修正 UI 及验证脚本后最终运行正常。未修改分析语义。

## A · 命名与注意

依据 [testMatch / testNamingH](../extensions/data_workbench/tests/testMatch.m)。ParentNaming 在 2、6、10 秒起始，ChildEye 事件为 [1,3)、[6.4,7)、[8,9)，均为类别 7。Slice 的 [0,3) 相对窗仅作登记检查。实际响应窗按原例以 Sequence.next 取下一次命名起点，减 0.1 秒，末窗固定到第 12 秒，得到 5.9、9.9、12 秒。

以类别相同、身份一致、完整覆盖的 left temporal Match 做 coversOnset，首个命名时已在看。修订为 startsWithin，按右 OnsetSec 取 first，保留第三个无响应锚点。Mutate 减起点得 0.4 秒延迟。此合成例起点唯一，以左命名起点键连接两支并筛除已在看的记录。命中要求 matched 且延迟在 [0,1] 秒，按 rows 汇总 1/2 = 0.50。把上限修订为 0.3 秒后两条均未命中，旧分支保留。真实数据不能未经检查假定起点唯一或观察完整。

![相对窗口登记](ui73c/windows.png)

## B · 行为序列

依据 [testSequence / testHistorical](../extensions/data_workbench/tests/testSequence.m)，使用 gap 和 transition 复现先后顺序效应。两条间隔为 0.5、1 秒，先过滤则为 2 秒，转移后筛 A→A 为空。跨试次和跨主体的邻居未被引入。并列例得到 −2 与 0 秒。另测端点接触、重复键、semi 多候选及身份缺失。见 [61](61_sequence_editor.md)。

## C · 窗口补全

依据 testMatch / testRegistryF。Observation 按 Anchor 起点后 3 秒截取，显式提供各窗 [0,8] 覆盖。按 WindowID 汇总时长与计数，左接 registry 得到时长 [2,1.5,NaN] 和计数 [2,1,NaN]。仅当 MatchStatus 为 observedEmpty 且 L_Selected=0 时，使用 Mutate.ifelse 新增 Confirmed，得到 [2,1.5,0]。原列未改。撤去覆盖声明后第三窗是 unknownCoverage。该未知分支仅在登记表核验，未重复手动补零。

![登记与汇总连接](ui73c/complete.png)
![紧凑窗口](ui73c/compact.png)

## 复核与边界

```matlab
base = fullfile(pwd,'extensions','data_workbench');
addpath(base,fullfile(base,'verification'));
assertSuccess(runtests(fullfile(base,'tests')));
folder = tempname;
mkdir(folder);
verifyWorkbenchShell(fullfile(folder,'shell'));
verifyReversibleWorkspace(fullfile(folder,'session'));
verifyEditors(folder);
verifySummaries(folder);
verifyTemporal(folder);
```

复杂表格需纵横滚动。没有测试任意深度来源链、所有嵌套组合、特殊外部历史、超大匹配场景、真实数据或不同 DPI。Analysis 的专用视图针对直接输出，进一步派生后请回到对应步骤查看角色。未发现必须修改分析引擎才能完成上述工作流的缺陷。

|文件|修改前后相同的 SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

未改动 multi-lib、原 VizSeek UI、播放或同步。没有进入 7.4。
